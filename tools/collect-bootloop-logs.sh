#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# In Lineage Recovery, enable ADB and run this script on the host.
set -euo pipefail
umask 077

if [[ ${1:-} == --help || $# -gt 1 ]]; then
    printf 'Usage: %s [output-directory]\n' "$0"
    printf 'Use ANDROID_SERIAL to select mist when several devices are attached.\n'
    exit "$(( $# > 1 ))"
fi

if [[ $(adb get-state) != recovery || $(adb shell getprop ro.product.device | tr -d '\r') != mist ]]; then
    printf 'Connect mist in recovery with ADB enabled.\n' >&2
    exit 1
fi

destination=${1:-.}
mkdir -p "$destination"
attempt=$(mktemp -d "$destination/mist-bootloop-XXXXXX")
logs="$attempt/mist-logs"
audit="$logs/recovery"
mkdir -p "$audit/uefi" "$audit/pstore"

# Pull Android's checkpoints separately from the evidence supplied by recovery.
# A failed boot can leave no checkpoint even when UEFI recorded its handoff.
metadata=/metadata
metadata_mount=
cleanup_metadata() {
    if [[ -n "$metadata_mount" ]]; then
        adb shell "umount '$metadata_mount' 2>/dev/null; rmdir '$metadata_mount'" >/dev/null 2>&1 || true
    fi
}
trap cleanup_metadata EXIT
if ! adb shell 'grep -q " /metadata " /proc/mounts'; then
    metadata=$(adb shell 'mktemp -d /tmp/mist-metadata-logs.XXXXXX' | tr -d '\r') || metadata=
    if [[ "$metadata" =~ ^/tmp/mist-metadata-logs\.[[:alnum:]]+$ ]]; then
        metadata_mount=$metadata
        adb shell "mount -t f2fs -o ro,norecovery /dev/block/by-name/metadata '$metadata'" || metadata=
    else
        metadata=
    fi
fi

if [[ -z "$metadata" ]]; then
    printf 'Recovery could not mount /metadata for inspection.\n' >"$logs/android-checkpoints.txt"
elif ! adb shell test -d "$metadata/mist-logs"; then
    printf '/metadata/mist-logs is absent.\n' >"$logs/android-checkpoints.txt"
elif adb pull "$metadata/mist-logs" "$logs/android"; then
    printf 'Pulled /metadata/mist-logs. Check early-init, post-fs and logger-started.\n' >"$logs/android-checkpoints.txt"
else
    printf '/metadata/mist-logs exists but the pull failed.\n' >"$logs/android-checkpoints.txt"
fi
cat "$logs/android-checkpoints.txt"
cleanup_metadata
metadata_mount=
trap - EXIT

adb shell 'for key in ro.boot.slot_suffix ro.boot.bootreason sys.boot.reason ro.boot.verifiedbootstate; do
    printf "%s=%s\n" "$key" "$(getprop "$key")"
done' >"$audit/boot-state.txt"
adb shell dmesg >"$audit/recovery-dmesg.txt" || true
adb logcat -b all -d -v threadtime >"$audit/recovery-logcat.txt" 2>&1 || true
if adb shell test -r /tmp/recovery.log; then
    adb exec-out cat /tmp/recovery.log >"$audit/recovery-install.log" || true
fi
adb pull /sys/fs/pstore/. "$audit/pstore/" >/dev/null 2>&1 || true
if adb shell test -r /proc/last_kmsg; then
    adb exec-out cat /proc/last_kmsg >"$audit/previous-kernel.txt" || true
fi

if command -v python3 >/dev/null && adb shell test -r /dev/block/by-name/rawdump; then
    python3 "$(dirname "$0")/collect-rawdump-logs.py" "$audit" || true
fi

# Read the persistent UEFI ring without mounting userdata or writing to logfs.
mountpoint=$(adb shell 'mktemp -d /tmp/mist-logfs.XXXXXX' | tr -d '\r')
if [[ ! $mountpoint =~ ^/tmp/mist-logfs\.[[:alnum:]]+$ ]]; then
    printf 'The recovery could not allocate a temporary mountpoint. Other logs: %s\n' "$audit" >&2
    exit 1
fi
cleanup() {
    adb shell "umount '$mountpoint' 2>/dev/null; rmdir '$mountpoint'" >/dev/null 2>&1 || true
}
trap cleanup EXIT

if adb shell "mount -t vfat -o ro /dev/block/by-name/logfs '$mountpoint'"; then
    for index in 0 1 2 3 4; do
        name="UefiLog$index.txt"
        if adb shell test -f "$mountpoint/$name"; then
            adb pull "$mountpoint/$name" "$audit/uefi/$name" >/dev/null
        fi
    done
fi

shopt -s nullglob
uefi_logs=("$audit"/uefi/*.txt)
if (( ${#uefi_logs[@]} )); then
    LC_ALL=C grep -ahiE 'Booting from slot|Booting Into|AvbSlotVerify|Public key used|HandleActiveSlotUnbootable|Loading Kernel|Starting Kernel|Jumping to Kernel|Start EBS|Watchdog' "${uefi_logs[@]}" >"$audit/uefi-summary.txt" || true
fi
printf 'Saved %d UEFI logs and recovery diagnostics in %s\n' "${#uefi_logs[@]}" "$logs"
