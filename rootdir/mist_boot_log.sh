#!/system/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Temporary mist boot diagnostics for the userdebug bring-up.
set -u
umask 077

logs=/metadata/mist-logs

if [ "${1:-}" = settings-anr ]; then
    # Run as system so the logger can read the system_server's mode-0600 traces.
    trace_dir="$logs/settings-anr"
    : >"$trace_dir/boot-start" || exit 1
    /system/bin/rm -f "$trace_dir/latest.txt" "$trace_dir/latest.next"
    saved=
    while :; do
        newest=
        for trace in /data/anr/anr_*; do
            [ -f "$trace" ] && [ "$trace" -nt "$trace_dir/boot-start" ] || continue
            process=$(/system/bin/grep -m 1 '^Cmd line: ' "$trace") || continue
            case "$process" in
                'Cmd line: com.android.settings'|'Cmd line: com.android.settings:'*) ;;
                *) continue ;;
            esac
            if [ -z "$newest" ] || [ "$trace" -nt "$newest" ]; then
                newest=$trace
            fi
        done
        if [ -n "$newest" ]; then
            trace=$newest
            revision=$(/system/bin/stat -c '%Y:%s' "$trace")
            candidate="$trace:$revision"
            if [ "$candidate" != "$saved" ] && /system/bin/head -c 524288 "$trace" >"$trace_dir/latest.next"; then
                /system/bin/mv -f "$trace_dir/latest.next" "$trace_dir/latest.txt"
                saved=$candidate
                /system/bin/sync
            fi
        fi
        /system/bin/sleep 4
    done
fi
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
    else
        /system/bin/rm -f "$logs/dmesg.next"
    fi
    /system/bin/sync
}

# Preserve raw startup, continuous high-priority messages and the latest raw
# log separately. Bound each stream for mist's 64 MiB metadata partition.
# Remove only captures from the previous boot so every file has one boot ID.
/system/bin/rm -f "$logs"/dmesg-early-*.txt "$logs"/dmesg.next "$logs"/dmesg.txt \
    "$logs"/logcat-early.txt "$logs"/logcat.txt "$logs"/logcat.txt.[123] \
    "$logs"/logcat-warnings.txt "$logs"/logcat-warnings.txt.[12] \
    "$logs"/logcat-warnings-error.txt "$logs"/logcat-dsp.txt "$logs"/logcat-dsp.txt.1 \
    "$logs"/logcat-dsp-error.txt \
    "$logs"/settings-anr-events.txt "$logs"/settings-anr-events.txt.1 \
    "$logs"/back-gesture.txt "$logs"/back-gesture.txt.1
save_dmesg 0

record_logcat() {
    exec /system/bin/logcat -b main -b system -b radio -b crash -b events \
        -v threadtime -v printable "$@"
}

(
    # mksh uses 512-byte units for the file-size limit.
    ulimit -f 8192 || exit 1
    record_logcat -f "$logs/logcat-early.txt"
) 2>"$logs/logcat-early-error.txt" &
early_logger=$!

elapsed=0
raw_logger=
warning_logger=
dsp_logger=
anr_logger=
back_logger=
while :; do
    if [ -z "$raw_logger" ] || ! kill -0 "$raw_logger" 2>/dev/null; then
        record_logcat -f "$logs/logcat.txt" -r 512 -n 3 \
            2>"$logs/logcat-error.txt" &
        raw_logger=$!
    fi
    if [ -z "$warning_logger" ] || ! kill -0 "$warning_logger" 2>/dev/null; then
        record_logcat -f "$logs/logcat-warnings.txt" -r 1024 -n 2 \
            '*:W' audioadsprpcd:S sscrpcd:S \
            2>"$logs/logcat-warnings-error.txt" &
        warning_logger=$!
    fi
    # Keep the noisy DSP streams without letting them evict other failures.
    if [ -z "$dsp_logger" ] || ! kill -0 "$dsp_logger" 2>/dev/null; then
        record_logcat -f "$logs/logcat-dsp.txt" -r 384 -n 1 \
            '*:S' audioadsprpcd:W sscrpcd:W 2>"$logs/logcat-dsp-error.txt" &
        dsp_logger=$!
    fi
    if [ -z "$anr_logger" ] || ! kill -0 "$anr_logger" 2>/dev/null; then
        record_logcat -f "$logs/settings-anr-events.txt" -r 256 -n 1 \
            --regex='com[.]android[.]settings' '*:S' am_anr:I ActivityManager:W \
            WindowManager:I InputDispatcher:I wm_create_activity:I &
        anr_logger=$!
    fi
    if [ -z "$back_logger" ] || ! kill -0 "$back_logger" 2>/dev/null; then
        record_logcat -f "$logs/back-gesture.txt" -r 256 -n 1 '*:S' \
            EdgeBackGestureHandler:V NoBackGesture:V NavigationModeController:V \
            BackAnimationController:V BackNavigationController:V WindowManagerShell:V \
            OverviewProxyService:D InputReader:I InputDispatcher:W &
        back_logger=$!
    fi
    /system/bin/sleep 2
    elapsed=$((elapsed + 2))
    case "$elapsed" in
        4|10|30) save_dmesg "$elapsed" ;;
        *) save_dmesg ;;
    esac
    if [ "$elapsed" -eq 30 ]; then
        kill "$early_logger" 2>/dev/null || true
        wait "$early_logger" 2>/dev/null || true
    fi
done
