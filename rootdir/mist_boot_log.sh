#!/system/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Temporary mist boot diagnostics for the userdebug bring-up.
set -u
umask 077

logs=/metadata/mist-logs
metadata_mounted=
while read -r source mountpoint remainder; do
    if [ "$mountpoint" = /metadata ]; then
        metadata_mounted=yes
        break
    fi
done </proc/mounts
if [ "$metadata_mounted" != yes ]; then
    /system/bin/log -t mist-boot-log -p e "/metadata is not mounted"
    exit 1
fi

if ! printf '%s\n' "$(/system/bin/getprop ro.boottime.init)" >"$logs/logger-started"; then
    /system/bin/log -t mist-boot-log -p e "Cannot write to $logs"
    exit 1
fi

save_dmesg() {
    # Use syslog(2), which the service's SELinux policy permits.
    if /system/bin/dmesg -S >"$logs/dmesg.next" 2>"$logs/dmesg-error.txt"; then
        /system/bin/mv -f "$logs/dmesg.next" "$logs/dmesg.txt"
        if [ "$#" -gt 0 ]; then
            /system/bin/cp "$logs/dmesg.txt" "$logs/dmesg-early-$1.txt"
        fi
    fi
    /system/bin/sync
}

# Keep startup captures separate from the logs that roll over during a hang.
# Bound the startup log on the 64 MiB metadata partition. If the cap is reached,
# the beginning stays intact and the normal rotating log continues separately.
/system/bin/rm -f "$logs"/dmesg-early-*.txt "$logs/logcat-early.txt"
save_dmesg 0
(
    ulimit -f 16384 || exit 1
    exec /system/bin/logcat -b main -b system -b radio -b crash -v threadtime \
        -f "$logs/logcat-early.txt"
) 2>"$logs/logcat-early-error.txt" &
early_logger=$!

elapsed=0
logger=
while :; do
    if [ -z "$logger" ] || ! kill -0 "$logger" 2>/dev/null; then
        /system/bin/logcat -b main -b system -b radio -b crash -v threadtime -f "$logs/logcat.txt" -r 512 -n 3 \
            2>"$logs/logcat-error.txt" &
        logger=$!
    fi
    /system/bin/sleep 2
    elapsed=$((elapsed + 2))
    case "$elapsed" in
        4|10|20|30) save_dmesg "$elapsed" ;;
        *) save_dmesg ;;
    esac
    if [ "$elapsed" -eq 30 ]; then
        kill "$early_logger" 2>/dev/null || true
        wait "$early_logger" 2>/dev/null || true
    fi
done
