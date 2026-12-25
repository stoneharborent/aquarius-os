#!/usr/bin/python3
"""Print the names of the files a Mac's Touch ID reader needs, one per line.

    mac-touchid-names.py FOLDER_WITH_HARDWARE_MAPS

Each hardware map (.dtb) with a Touch ID reader can name them. The first two
below are what the driver asks for when a map names none. Used by
11-mac-hardware.sh, tested by tests/test-touchid-names.py.
"""
import pathlib
import re
import struct
import sys

DEFAULTS = {"apple/mesa_calibration.bin", "apple/msrk-j700.bin"}
READER = b"apple,mesa-fingerprint"
SAFE = re.compile(r"apple/[A-Za-z0-9_.-]+\.bin")


def nodes(blob):
    """Every part of one hardware map, as a dictionary of its properties."""
    magic, _, at, names_at = struct.unpack_from(">4I", blob)
    if magic != 0xD00DFEED:
        raise ValueError("not a hardware map")
    open_nodes = []
    while True:
        (token,) = struct.unpack_from(">I", blob, at)
        at += 4
        if token == 1:  # a part begins, with its name
            open_nodes.append({})
            at = blob.index(b"\0", at) + 1
        elif token == 2:  # it ends
            yield open_nodes.pop()
        elif token == 3:  # a property
            size, name = struct.unpack_from(">2I", blob, at)
            name = blob[names_at + name:blob.index(b"\0", names_at + name)].decode()
            open_nodes[-1][name] = blob[at + 8:at + 8 + size]
            at += 8 + size
        elif token == 9:  # the end
            return
        elif token != 4:  # 4 is padding
            raise ValueError(f"unknown token {token}")
        at = (at + 3) & ~3


def names_in(folder):
    """The names, and how many maps have a reader."""
    found, readers = set(DEFAULTS), 0
    for path in sorted(pathlib.Path(folder).glob("*.dtb")):
        for node in nodes(path.read_bytes()):
            if READER not in node.get("compatible", b"").split(b"\0"):
                continue
            readers += 1
            for name in node.get("firmware-name", b"").split(b"\0"):
                if name and not SAFE.fullmatch(name.decode()):
                    raise ValueError(f"{path}: strange file name {name!r}")
                if name:
                    found.add(name.decode())
    return found, readers


if __name__ == "__main__":
    names, count = names_in(sys.argv[1])
    if not count:
        sys.exit(f"no hardware map in {sys.argv[1]} has a Touch ID reader")
    print("\n".join(sorted(names)))
