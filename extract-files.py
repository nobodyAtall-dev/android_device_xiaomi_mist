#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0

import os
import sys
from pathlib import Path

# Use the same extract-utils checkout as the linked LineageOS source tree.
android_root = Path(os.environ.get('ANDROID_BUILD_TOP', '/home/hashysingh/android/lineage'))
sys.path.insert(0, str(android_root / 'tools' / 'extract-utils'))

from extract_utils.fixups_lib import lib_fixups as common_lib_fixups
from extract_utils.fixups_blob import blob_fixup
from extract_utils.main import ExtractUtils, ExtractUtilsModule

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


def load_blob_fixups():
    # Rename exact DT_NEEDED entries so the stock binaries retain their own ABI
    # while source-built modules can use the canonical SONAMEs.
    fixups = {}
    inventory = Path(__file__).with_name('stock-elf-fixups.txt')
    for line in inventory.read_text().splitlines():
        if not line or line.startswith('#'):
            continue
        dest, *dependencies = line.split()
        fixup = blob_fixup()
        for soname in dependencies:
            fixup.replace_needed(soname, soname.removesuffix('.so') + '_mist.so')
        fixups[dest] = fixup

    # assemble_vintf stamps the SELinux version used by the current ROM build.
    for sku in ('parrot', 'ravelin'):
        fixups[f'vendor/etc/vintf/manifest_{sku}.xml'] = blob_fixup().regex_replace(
            r'(?m)^    <sepolicy>\s*<version>202404</version>\s*</sepolicy>\r?\n',
            '',
        )
    return fixups


module = ExtractUtilsModule(
    'mist',
    'xiaomi',
    blob_fixups=load_blob_fixups(),
    lib_fixups={
        **common_lib_fixups,
        odm_libraries: use_odm_module,
    },
)

if __name__ == '__main__':
    ExtractUtils.device(module).run()
