#!/usr/bin/env bash
set -euo pipefail
root="$(realpath "${1:-${ANDROID_BUILD_TOP:-$PWD}}")"
base="$(cd "$(dirname "$0")" && pwd)/patches"
test -d "$root/build/make"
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
