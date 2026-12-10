#!/usr/bin/env bash
set -euo pipefail
root="$(realpath "${1:-${ANDROID_BUILD_TOP:-$PWD}}")"
rebuild="$(cd "$(dirname "$0")" && pwd)"
patch_sets=("$rebuild/patches")
case "${2:-}" in
    "") ;;
    --source-kernel) patch_sets+=("$rebuild/source-kernel-patches") ;;
    *) echo "Usage: $0 [android-root] [--source-kernel]" >&2; exit 2 ;;
esac
test -d "$root/build/make"
for base in "${patch_sets[@]}"; do
    while IFS= read -r -d '' patch; do
        rel="${patch#"$base"/}"
        project="${rel%/*}"
        test "$project" != "$rel"
        dir="$root/$project"
        test -d "$dir" || { echo "Missing project: $project" >&2; exit 1; }
        test "$(git -C "$dir" rev-parse --show-toplevel)" = "$dir"
        if git -C "$dir" apply --reverse --check "$patch" 2>/dev/null; then
            echo "Already applied: $rel"
        else
            git -C "$dir" apply --check "$patch"
            git -C "$dir" apply "$patch"
            echo "Applied: $rel"
        fi
    done < <(find "$base" -type f -name '*.patch' -print0 | sort -z)
done
