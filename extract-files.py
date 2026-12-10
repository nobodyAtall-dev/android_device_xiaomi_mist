#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0

import os
import re
import sys
from pathlib import Path

# Use the same extract-utils checkout as the linked LineageOS source tree.
android_root = Path(os.environ.get('ANDROID_BUILD_TOP', '/home/hashysingh/android/lineage'))
sys.path.insert(0, str(android_root / 'tools' / 'extract-utils'))

from extract_utils.fixups_lib import lib_fixups as common_lib_fixups
from extract_utils.fixups_blob import blob_fixup
from extract_utils.main import ExtractUtils, ExtractUtilsModule

from ims_compat import patch_ims_apk
from init_compat import stock_init_replacements

# Stock has distinct copies of these libraries under both vendor and ODM.
odm_libraries = (
    'libMiDispDevManager',
    'libaxmlparsefirst',
    'libcolortempmode',
    'libdither',
    'libflatmode',
    'libfpsmonitor',
    'libhdrmode',
    'libhistprocess',
    'libmiBrightness',
    'libmiSensorCtrl',
    'libmiXmlParser',
    'libmi_dspp',
    'libpaperMode',
    'libsdr2hdr',
    'libsre',
    'libtruetone',
    'libvideomode',
)


def use_odm_module(lib: str, partition: str) -> str:
    return f'{lib}_odm' if partition == 'odm' else lib


def use_system_ims_module(lib: str, partition: str) -> str:
    return f'{lib}_ims_system' if partition == 'system_ext' else lib


def fix_ims_apk(_ctx, _file, file_path, **_kwargs):
    patch_ims_apk(Path(file_path))


def route_fingerprint_touches(_ctx, _file, file_path, **_kwargs):
    # getSensorProps() stores four packed booleans. Clear only the third,
    # halHandlesDisplayTouches, so Lineage delivers pointer events to the
    # stock HAL's existing callbacks instead of waiting for HyperOS touch routing.
    path = Path(file_path)
    original = bytes.fromhex('e8 77 40 b9 20 44 00 0f 7c 03 40 f9 e9 2b 45 29')
    replacement = bytes.fromhex('e8 77 40 b9 00 04 00 0f 7c 03 40 f9 e9 2b 45 29')
    data = path.read_bytes()
    if data.count(original) != 1:
        raise ValueError(f'Unexpected Mist fingerprint HAL signature: {path}')
    path.write_bytes(data.replace(original, replacement, 1))


def load_blob_fixups():
    # Rename exact DT_NEEDED entries so the stock binaries retain their own ABI
    # while source-built modules can use the canonical SONAMEs.
    fixups = {
        'system_ext/priv-app/ims/ims.apk': blob_fixup().call(fix_ims_apk, need_tmp_dir=False),
        'vendor/bin/hw/android.hardware.biometrics.fingerprint-service.odm': blob_fixup().call(
            route_fingerprint_touches, need_tmp_dir=False,
        ),
        # Use the bootloader's Ravelin SKU when the shared media script cannot read the SoC ID.
        'vendor/bin/init.qti.media.sh': blob_fixup().regex_replace(
            r'case "\$soc_hwid" in\n            568\|602\|581\|582\)',
            'case "$(getprop ro.boot.product.vendor.sku):$soc_hwid" in\n'
            '            ravelin:*|*:568|*:602|*:581|*:582)',
        ),
        'vendor/etc/init/fingerprint-odm.rc': blob_fixup().regex_replace(
            'android.hardware.biometrics.fingerprint.IFingerprint/virtual',
            'android.hardware.biometrics.fingerprint.IFingerprint/default',
        ),
    }
    # The Qualcomm AVC decoder produces green Surface playback on Mist.
    # Prefer Android's software AVC decoder while keeping hardware available.
    for codec_config in ('media_codecs.xml', 'media_codecs_parrot_v2.xml', 'media_codecs_ravelin.xml'):
        fixups[f'vendor/etc/{codec_config}'] = blob_fixup().regex_replace(
            r'(<MediaCodec name="c2\.qti\.avc\.decoder(?:\.low_latency)?" type="video/avc")(\s*>)',
            r'\1 rank="2048"\2',
        )

    inventory = Path(__file__).with_name('stock-elf-fixups.txt')
    for line in inventory.read_text().splitlines():
        if not line or line.startswith('#'):
            continue
        dest, *dependencies = line.split()
        fixup = blob_fixup()
        for soname in dependencies:
            fixup.replace_needed(soname, soname.removesuffix('.so') + '_mist.so')
        fixups[dest] = fixup

    # CamX caches the plane-layout callback after closing its dlopen handle.
    # Keep the stock provider mapped for the lifetime of the caller.
    fixups['vendor/lib64/libcamximageformatutils.so'].add_needed(
        'libcamxexternalformatutils.so',
    )

    # The vendor libnativewindow stub exposes these NDK APIs without version tags.
    nativewindow_imports = {
        'vendor/lib64/libMiPhotoFilter.so': (
            'AHardwareBuffer_allocate',
            'AHardwareBuffer_describe',
            'AHardwareBuffer_isSupported',
            'AHardwareBuffer_lockPlanes',
            'AHardwareBuffer_release',
            'AHardwareBuffer_unlock',
        ),
        'vendor/lib64/libarcsoft_beautyshot.so': (
            'AHardwareBuffer_allocate',
            'AHardwareBuffer_describe',
            'AHardwareBuffer_lock',
            'AHardwareBuffer_release',
            'AHardwareBuffer_unlock',
        ),
    }
    for path, symbols in nativewindow_imports.items():
        fixup = fixups[path] = blob_fixup()
        for symbol in symbols:
            fixup.clear_symbol_version(symbol)

    # assemble_vintf stamps the SELinux version used by the current ROM build.
    for sku in ('parrot', 'ravelin'):
        fixups[f'vendor/etc/vintf/manifest_{sku}.xml'] = blob_fixup().regex_replace(
            r'(?m)^    <sepolicy>\s*<version>202404</version>\s*</sepolicy>\r?\n',
            '',
        )

    # These stock services defaulted to root. Current init requires an explicit user.
    implicit_root_services = {
        'vendor/etc/init/hw/init.qcom.rc': (
            'vendor.ssr_setup',
            'vendor.wigig_supplicant',
            'dhcpcd_wlan0',
            'dhcpcd_bond0',
            'dhcpcd_p2p',
            'dhcpcd_wigig0',
            'iprenew_wlan0',
            'iprenew_bond0',
            'iprenew_p2p',
            'iprenew_wigig0',
            'dhcpcd_bt-pan',
            'iprenew_bt-pan',
            'wifi-sdio-on',
            'qlogd',
            'vendor.power_off_alarm',
            'bugreport',
        ),
        'vendor/etc/init/hw/init.target.rc': (
            'vendor.mdm_launcher',
        ),
        'vendor/etc/init/init.boot_mode.rc': (
            'boot_mode',
        ),
        'vendor/etc/init/qms.rc': (
            'vendor.qms',
        ),
        'vendor/etc/init/vendor.dpmd.rc': (
            'vendor.dpmd',
        ),
        'vendor/etc/init/vendor.xiaomi.hardware.displayfeature_aidl-service.rc': (
            'svi_on',
        ),
    }
    for path, names in implicit_root_services.items():
        services = '|'.join(re.escape(name) for name in names)
        fixups[path] = blob_fixup().regex_replace(
            rf'(?m)^(service[ \t]+(?:{services})[ \t]+(?:[^\r\n]*\\\r?\n)*[^\r\n]*)(\r?\n)',
            r'\1\2    user root\2',
        )
    for path, replacements in stock_init_replacements().items():
        fixup = fixups.setdefault(path, blob_fixup())
        for pattern, replacement in replacements:
            fixup.regex_replace(pattern, replacement)
    return fixups


module = ExtractUtilsModule(
    'mist',
    'xiaomi',
    blob_fixups=load_blob_fixups(),
    lib_fixups={
        **common_lib_fixups,
        odm_libraries: use_odm_module,
        (
            'vendor.qti.diaghal-V1-ndk',
            'vendor.qti.diaghal@1.0',
            'vendor.qti.ImsRtpService-V2-ndk',
        ): use_system_ims_module,
    },
)

if __name__ == '__main__':
    ExtractUtils.device(module).run()
