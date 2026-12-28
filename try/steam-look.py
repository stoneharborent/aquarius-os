"""Does Valve's client treat btrfs in a special way? Looks for the words and the numbers in its programs.

    steam-look.py FOLDER
"""
import os
import re
import struct
import sys

WORDS = re.compile(rb"btrfs|copy-on-write|copy on write|nocow|no_cow|chattr|steamapps.downloading|steamapps.temp|shadercache|EXDEV|cross-device|same volume|same device|symlink", re.I)
AROUND = re.compile(rb"[^ -~]+")
# The number by which statfs() names btrfs, and the call that sets a file's flags.
NUMBERS = {"btrfs": 0x9123683E, "FS_IOC_SETFLAGS (64)": 0x40086602, "FS_IOC_SETFLAGS (32)": 0x40046602,
           "FS_IOC_GETFLAGS (64)": 0x80086601, "FS_IOC_GETFLAGS (32)": 0x80046601}


def arm64(code, number):
    """How often an ARM program makes this number: the low half, then the high half, within a few steps."""
    def step(instruction):  # for any of the 32 registers, in 32 or 64 bits
        a, b, c, d = struct.pack("<I", instruction)
        return b"[" + b"".join(re.escape(bytes([a + r])) for r in range(32)) + b"]" + re.escape(bytes([b, c])) + b"[" + re.escape(bytes([d])) + re.escape(bytes([d | 0x80])) + b"]"
    low, high = step(0x52800000 | (number & 0xFFFF) << 5), step(0x72A00000 | (number >> 16) << 5)
    return sum(1 for m in re.finditer(low, code, re.S) if m.start() % 4 == 0 and re.search(high, code[m.end():m.end() + 24], re.S))


for folder, _, names in os.walk(sys.argv[1]):
    for name in names:
        path = os.path.join(folder, name)
        if os.path.islink(path) or os.path.getsize(path) < 50000 or "cef" in name:
            continue
        with open(path, "rb") as file:
            data = file.read()
        if data[:4] != b"\x7fELF":
            continue
        machine = struct.unpack_from("<H", data, 18)[0]
        found = {what: arm64(data, n) if machine == 183 else data.count(struct.pack("<I", n)) for what, n in NUMBERS.items()}
        words = set()
        for m in WORDS.finditer(data):
            before, after = data[max(0, m.start() - 90):m.start()], data[m.start():m.end() + 90]
            words.add((AROUND.split(before)[-1] + AROUND.split(after)[0]).decode())
        words = sorted(words)
        if any(found.values()) or words:
            print(os.path.relpath(path, sys.argv[1]), f"(machine {machine})", {k: v for k, v in found.items() if v})
            for word in words[:40]:
                print("     ", word)
