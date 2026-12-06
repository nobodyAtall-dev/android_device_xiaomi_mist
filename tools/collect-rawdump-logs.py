#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Read only the named kernel logs from mist's Qualcomm rawdump."""

from pathlib import Path
import struct
import subprocess
import sys

BLOCK_SIZE = 4096
SECTION = struct.Struct("<IIIQQQQ20s")
LOG_NAMES = {b"md_kmsg", b"md_KDMESG.BIN", b"md_KCONSOLE.BIN"}


def read_blocks(start, count):
    return subprocess.check_output([
        "adb", "exec-out", "dd", "if=/dev/block/by-name/rawdump",
        f"bs={BLOCK_SIZE}", f"skip={start}", f"count={count}", "status=none",
    ])


def find_logs(header, count, size, start):
    if start + count * SECTION.size > len(header):
        return {}
    logs = {}
    for index in range(count):
        valid, _, _, offset, length, _, _, name = SECTION.unpack_from(
            header, start + index * SECTION.size
        )
        name = name.split(b"\0", 1)[0]
        if valid & 1 and name in LOG_NAMES:
            if start + count * SECTION.size <= offset and 0 < length <= 1024 * 1024:
                if offset + length <= size:
                    logs[name] = (offset, length)
    return logs


def main():
    destination = Path(sys.argv[1])
    header = read_blocks(0, 4)
    if len(header) < 56 or not header.startswith(b"Raw_Dmp!"):
        return
    valid, = struct.unpack_from("<I", header, 12)
    dump_size, = struct.unpack_from("<Q", header, 36)
    count, = struct.unpack_from("<I", header, 52)
    if not valid & 1:
        return

    # Standard Qualcomm layout, and the extended header observed on mist.
    logs = max((find_logs(header, count, dump_size, start) for start in (56, 88)), key=len)
    for name, (offset, length) in logs.items():
        first_block, displacement = divmod(offset, BLOCK_SIZE)
        blocks = (displacement + length + BLOCK_SIZE - 1) // BLOCK_SIZE
        data = read_blocks(first_block, blocks)
        if len(data) >= displacement + length:
            target = destination / f"rawdump-{name.decode('ascii')}.log"
            target.write_bytes(data[displacement:displacement + length])
    if logs:
        print("Qualcomm rawdump kernel logs saved. The dump may be from an earlier boot.")


if __name__ == "__main__":
    main()
