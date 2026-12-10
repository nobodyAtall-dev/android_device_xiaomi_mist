# SPDX-License-Identifier: Apache-2.0

import re

# Stock init actions rejected for using private system properties.
legacy_triggers = {
    'vendor/etc/init/factorybsp_service.rc': (
        'persist.sys.factory.ata_manual',
    ),
    'vendor/etc/init/factorybsp_service_qcom.rc': (
        'ro.factory_mode',
    ),
    'vendor/etc/init/hw/init.qcom.rc': (
        'persist.debug.trace',
        'persist.sys.mba_boot_timeout',
        'persist.sys.modem_auth_timeout',
        'persist.sys.pil_proxy_timeout',
        'persist.sys.qlogd',
        'persist.sys.ssr.enable_debug',
    ),
    'vendor/etc/init/hw/init.qti.kernel.rc': (
        'persist.sys.mba_boot_timeout',
        'persist.sys.modem_auth_timeout',
        'persist.sys.pil_proxy_timeout',
        'persist.sys.ssr.enable_debug',
        'persist.sys.stability.smartfocusio.v1',
        'persist.sys.stability.smartfocusio.v3',
    ),
    'vendor/etc/init/hw/init.target.rc': (
        'persist.sys.cota.carrier',
        'ro.miui.customized.region',
    ),
    'vendor/etc/init/hypsys_vendor.rc': (
        'persist.sys.abreuse.abstatus',
    ),
    'vendor/etc/init/init.boot_mode.rc': (
        'sys.bootmode.enable',
    ),
    'vendor/etc/init/vendor.xiaomi.hardware.cld_aidl-service.rc': (
        'persist.sys.stability.smartgc.count',
        'persist.sys.stability.smartgc.ctrl',
    ),
}


def mist_property(name: str) -> str:
    if name.startswith('persist.'):
        return 'persist.vendor.mist.stock.' + name.removeprefix('persist.')
    if name.startswith('ro.'):
        return 'ro.vendor.mist.stock.' + name.removeprefix('ro.')
    return 'vendor.mist.stock.' + name


def stock_init_replacements():
    changes = {
        path: tuple(
            (rf'(?<![\w.-]){re.escape(prop)}(?![\w.-])', mist_property(prop))
            for prop in props
        )
        for path, props in legacy_triggers.items()
    }
    changes['vendor/etc/init/factorybsp_service.rc'] += (
        (r'(?m)^on early-init\n    setprop ro.vendor.build.display.wtid \$\{ro.system.build.display.wtid\}\n\n', ''),
    )
    # The stock HAL chooses its backend once, when it opens the LED activate node.
    # Prepare the trigger and ownership before allowing the service to start.
    changes['vendor/etc/init/mist-vendor.qti.hardware.vibrator.service.rc'] = (
        (
            r'(?m)^    group system input\n\non late-init\n    write /sys/class/leds/vibrator/trigger "transient"$',
            '''    group system input
    disabled

on property:vendor.all.modules.ready=1
    wait /sys/class/leds/vibrator/trigger 5
    write /sys/class/leds/vibrator/trigger transient
    chown system system /sys/class/leds/vibrator/trigger
    chown system system /sys/class/leds/vibrator/activate
    chown system system /sys/class/leds/vibrator/brightness
    chown system system /sys/class/leds/vibrator/duration
    chown system system /sys/class/leds/vibrator/state
    start vendor.qti.vibrator''',
        ),
    )
    # The factory HAL requires the stock manufacturing environment.
    changes['vendor/etc/init/factorybsp_service_qcom.rc'] += (
        (r'(?m)^(service interfaces\.factoryInterface-V1-service [^\n]+\n    class late_start\n)(?!    disabled\n)',
         r'\1    disabled\n'),
    )
    path = 'vendor/etc/init/hw/init.qcom.rc'
    changes[path] += (
        (r'(?m)^service qmiproxy /system/bin/qmiproxy\n(?:[ \t]+[^\n]+\n)*', ''),
        (r'(?m)^service qti-testscripts /system/bin/sh /product/etc/init\.qcom\.testscripts\.sh\n'
         r'(?:[ \t]+[^\n]+\n)*\n?', ''),
        (r'(?m)^    start qti-testscripts\n', ''),
        (r'(?m)^    exec u:r:vendor_qti_init_shell:s0 -- /vendor/bin/init\.qcom\.early_boot\.sh\n', ''),
        (r'(?m)^    exec u:r:vendor_qti_init_shell:s0 -- /vendor/bin/init\.qti\.can\.sh\n', ''),
        (r'(?m)^    setprop ro\.sf\.lcd_density \$\{vendor\.display\.lcd_density\}\n', ''),
        (r'(?m)^service (?:esepmdaemon|ptt_socket_app|ptt_ffbm) [^\n]+\n'
         r'(?:[ \t]+[^\n]+\n)*\n?', ''),
        (r'(?m)^    mount tracefs tracefs /sys/kernel/tracing\n', ''),
        (r'(?m)^    write /sys/bus/platform/devices/1d84000\.ufshc/clkscale_enable [01]\n', ''),
        (r'(?m)^    symlink /sdcard /(?:mnt/sdcard|storage/sdcard0)\n', ''),
        (r'(?m)^    symlink /vendor/(?:firmware_mnt|bt_firmware|dsp) /(?:firmware|bt_firmware|dsp)\n', ''),
    )
    # Use the normal USB gadget HAL settings and set the product string directly.
    changes['vendor/etc/init/hw/init.qcom.usb.rc'] = (
        (r'(?m)^    exec u:r:vendor_qti_init_shell:s0(?: - system usb)? -- /vendor/bin/init\.qcom\.usb\.sh$',
         '    setprop vendor.usb.product_string ${ro.product.model}'),
    )
    # Neither of these ODM touch helper scripts ships in the Mist dump.
    changes['odm/etc/init/vendor.xiaomi.hw.touchfeature-service.rc'] = (
        (r'(?m)^    wait /dev/kmsg\n    start touch-kmsg-init-sh\n', ''),
        (r'(?m)^service (?:panel-info-sh|touch-kmsg-init-sh) [^\n]+\n'
         r'(?:[ \t]+[^\n]+\n)*\n?', ''),
        (r'\n[ \t\n]*\Z', '\n'),
    )
    # Stock-only diagnostics need their original framework or policy.
    changes['vendor/etc/init/mi_ric.rc'] = (
        (r'(?s)\A.*\Z', '# MIUI I/O diagnostics are disabled on LineageOS.\n'),
    )
    changes['vendor/etc/init/init.charge_logger.rc'] = (
        (r'(?s)\A.*\Z', '# The stock charging CSV logger is disabled on LineageOS.\n'),
    )
    changes['vendor/etc/init/init.eu_mode.rc'] = (
        (r'(?s)\A.*\Z', '# Stock EU charging setup depends on the HyperOS region configuration.\n'),
    )
    # Keep the camera provider on Lineage's VM tuning policy.
    changes['vendor/etc/init/vendor.qti.camera.provider-service_64.rc'] = (
        (r'(?m)^on property:vendor\.camera\.vm\.status=\*\n'
         r'    exec u:r:vendor_qti_init_shell:s0 -- /vendor/bin/init\.qti\.cam\.perfopt\.sh\n\n',
         "# Leave camera VM tuning to the Lineage memory policy.\n"),
    )
    changes['vendor/etc/init/vendor.qti.cdsprpc-service.rc'] = (
        (r'(?m)^(service vendor\.cdsprpcd /vendor/bin/cdsprpcd rootpd cdsp\n   class main\n)',
         r'\1   disabled\n'),
    )
    path = 'vendor/etc/init/hw/init.qti.kernel.rc'
    changes[path] += (
        (r'(?m)^    write /dev/cpuctl/(?:background|foreground|top-app)/cpu\.uclamp\.(?:sched_boost_no_override|colocate) [01]\n', ''),
        # Keep the later property and charger triggers. The early duplicate
        # can race the stock early-boot remoteproc hooks.
        (r'(?m)^on post-fs-data && property:vendor\.all\.modules\.ready=1\n'
         r'    # Late attach SOCCP and start ADSP and CDSP\n    start start-subsys\n\n', ''),
        (r'(?m)^    mount tracefs tracefs /sys/kernel/tracing\n', ''),
        (r'(?m)^    write /proc/sys/kernel/printk [^\n]+\n', ''),
        (r'(?m)^service memory-(?:init|post)-boot [^\n]+\n(?:[ \t]+[^\n]+\n)*\n?', ''),
        (r'(?m)^    start memory-(?:init|post)-boot\n', ''),
    )
    path = 'vendor/etc/init/hw/init.target.rc'
    changes[path] += (
        (r'(?m)^    write /proc/sys/kernel/printk_devkmsg [^\n]+\n', ''),
        (r'(?m)^    insmod /vendor/lib/modules/(?:mi_schedule|metis|migt|millet_core|binder_gki|millet_binder|millet_hs|millet_pkg|millet_sig|millet_oem_cgroup)[.]ko\n', ''),
    )
    changes['vendor/etc/init/hw/init.qti.ufs.rc'] = (
        (r'(?m)^    exec [^\n]* /vendor/bin/init\.qti\.ufs\.debug\.sh\n', ''),
    )
    changes['vendor/etc/init/init.qti.qcv.rc'] = (
        (r'(?m)(^    exec )u:r:vendor_qti_init_shell:s0( -- /vendor/bin/init\.qti\.qcv\.sh$)',
         r'\1u:r:vendor_mist_qcv:s0\2'),
        (r'(?m)^    # Set ro.boot.product.vendor.sku to soc_name\n', ''),
        (r'(?m)^    setprop ro.boot.product.vendor.sku [^\n]+\n', ''),
        (r'(?m)^    setprop ro.odm.build.media_performance_class [^\n]+\n', ''),
    )
    changes['vendor/bin/init.qti.qcv.sh'] = (
        (r'(?m)^(soc_id|chip_id)=`cat (/[^ ]+)` 2> /dev/null$', r'read -r \1 < \2'),
        (r'(?m)^( *)setprop ', r'\1/vendor/bin/setprop '),
    )
    changes['vendor/bin/init.kernel.post_boot.sh'] = (
        # Android's own init and mmd manage swap on LineageOS.
        (r'(?m)^\s*configure_zram_parameters[ \t]*\n', ''),
    )
    changes['vendor/etc/ueventd.rc'] = (
        # Apply stock init's owner and mode when the Bluetooth UART appears.
        (r'(?m)^(/dev/ttyHS1[^\n]*\n)',
         r'/dev/ttyHS0               0660   bluetooth  net_bt\n\1'),
        # Stock puts this subsystem rule in system ueventd.rc.
        (r'(?m)^(subsystem mem_buf_vm\n    devname uevent_devpath\n    dirname /dev/mem_buf_vm\n)',
         r'\1\nsubsystem mi_display\n    devname uevent_devpath\n'
         r'    dirname /dev/mi_display\n\n/dev/mi_display/disp_feature    0664   system     system\n'),
    )
    changes['vendor/bin/init.qcrild.sh'] = (
        # Stock Mist ships no qmiproxy executable. Keep the legacy SGLTE
        # modem-index assignment and remove the calls to the missing service.
        (r'(?m)^        case "\$baseband" in\n'
         r'            "svlte2a" \| "csfb"\)\n'
         r'              start qmiproxy\n'
         r'            ;;\n'
         r'            "sglte" \| "sglte2" \)\n'
         r'              if \[ "x\$sgltecsfb" != "xtrue" \]; then\n'
         r'                  start qmiproxy\n'
         r'              else\n'
         r'                  setprop persist\.vendor\.radio\.voice\.modem\.index 0\n'
         r'              fi\n'
         r'            ;;\n'
         r'        esac$',
         '        case "$baseband" in\n'
         '            "sglte" | "sglte2")\n'
         '                if [ "x$sgltecsfb" = "xtrue" ]; then\n'
         '                    setprop persist.vendor.radio.voice.modem.index 0\n'
         '                fi\n'
         '                ;;\n'
         '        esac'),
    )
    changes['vendor/bin/system_dlkm_modprobe.sh'] = (
        (r'(?ms)^SYSTEM_DLKM_DIR=.*\Z', '''# Let Android modprobe read the module list and dependency files directly.
for dir in /system_dlkm/lib/modules /system_dlkm/lib/modules/*; do
    if [ -s "$dir/modules.load" ]; then
        exec /vendor/bin/modprobe -b -s --all="$dir/modules.load"
    fi
done
echo "gki.modprobe: no nonempty system_dlkm modules.load" >&2
exit 1
'''),
    )
    changes['vendor/bin/vendor_modprobe.sh'] = (
        (r'(?ms)^VENDOR_DIR=.*\Z', '''# Android modprobe reads modules.load, modules.dep, and modules.blocklist.
for dir in /vendor_dlkm/lib/modules /vendor/lib/modules; do
    if [ ! -s "$dir/modules.load" ]; then
        continue
    fi
    if ! /vendor/bin/modprobe -b -s --all="$dir/modules.load"; then
        # As on stock, allow individual module failures after the first load.
        if ! read -r first_module < "$dir/modules.load" || [ -z "$first_module" ] ||
            ! /vendor/bin/modprobe -b -s -d "$dir" "$first_module"; then
            echo "vendor.modprobe: unable to load first module from $dir/modules.load" >&2
            exit 1
        fi
        echo "vendor.modprobe: some modules failed to load from $dir/modules.load" >&2
    fi
    exec /vendor/bin/setprop vendor.all.modules.ready 1
done
echo "vendor.modprobe: no nonempty vendor_dlkm modules.load" >&2
exit 1
'''),
    )
    return changes
