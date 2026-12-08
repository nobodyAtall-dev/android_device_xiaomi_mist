#!/vendor/bin/sh
# SPDX-License-Identifier: Apache-2.0

boot_mode="$(/vendor/bin/getprop ro.boot.mode)"
attempt=0
while [ "$attempt" -lt 10 ]; do
    set -- /sys/class/remoteproc/remoteproc*/name
    [ -f "$1" ] && break
    attempt=$((attempt + 1))
    /vendor/bin/toybox_vendor sleep 1
done
[ -f "$1" ] || exit 1

status=0
cdsp_present=false
for name_file do
    IFS= read -r name 2>/dev/null < "$name_file" || continue
    case "$name" in
        *.remoteproc-soccp) ;;
        *.remoteproc-cdsp)
            [ "$boot_mode" != charger ] || continue
            cdsp_present=true
            ;;
        *.remoteproc-adsp)
            [ "$boot_mode" != charger ] || continue
            ;;
        *) continue ;;
    esac

    state_file="${name_file%/name}/state"
    if ! IFS= read -r state 2>/dev/null < "$state_file"; then
        status=1
        continue
    fi
    case "$state" in
        running|attached) continue ;;
    esac
    printf '%s\n' start > "$state_file" || status=1
done
if [ "$cdsp_present" = true ] &&
    [ "$(/vendor/bin/getprop vendor.fastrpc.disable.cdsprpcd.daemon)" != 1 ]; then
    /vendor/bin/setprop vendor.mist.cdsp.present 1 || status=1
fi
exit "$status"
