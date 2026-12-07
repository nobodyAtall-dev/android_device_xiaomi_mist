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

if ! /system/bin/getprop ro.boottime.init >"$logs/logger-started"; then
    /system/bin/log -t mist-boot-log -p e "Cannot write to $logs"
    exit 1
fi

/system/bin/sync

if [ -f "$logs/dmesg.txt" ]; then
    /system/bin/mv -f "$logs/dmesg.txt" "$logs/dmesg.previous.txt"
fi

logger=
while :; do
    if /system/bin/dmesg >"$logs/dmesg.next" 2>"$logs/dmesg-error.txt"; then
        /system/bin/mv -f "$logs/dmesg.next" "$logs/dmesg.txt"
    fi
    if [ -z "$logger" ] || ! kill -0 "$logger" 2>/dev/null; then
        /system/bin/logcat -b main -b system -b radio -b crash -b kernel -v threadtime -f "$logs/logcat.txt" -r 512 -n 3 \
            2>"$logs/logcat-error.txt" &
        logger=$!
    fi
    /system/bin/sync
    /system/bin/sleep 2
done
