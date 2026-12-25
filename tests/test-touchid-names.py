#!/usr/bin/env python3
"""Tests build_files/mac-touchid-names.py on small hardware maps made here."""
import importlib.util
import pathlib
import struct
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("names", HERE.parent / "build_files/mac-touchid-names.py")
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


def pad(data):
    return data + b"\0" * (-len(data) % 4)


def make_map(**properties):
    """A map with one part inside the root, holding these properties."""
    strings, body = b"", b""
    for name, value in properties.items():
        body += struct.pack(">3I", 3, len(value), len(strings)) + pad(value)
        strings += name.replace("_", "-").encode() + b"\0"
    tree = struct.pack(">I", 1) + pad(b"\0") + struct.pack(">I", 1) + pad(b"reader@0\0")
    tree += body + struct.pack(">4I", 4, 2, 2, 9)
    header = struct.pack(">10I", 0xD00DFEED, 40 + len(tree) + len(strings), 40, 40 + len(tree), 0, 17, 16, 0,
                         len(strings), len(tree))
    return header + tree + strings


class Names(unittest.TestCase):
    def look(self, *maps):
        with tempfile.TemporaryDirectory() as folder:
            for number, blob in enumerate(maps):
                pathlib.Path(folder, f"{number}.dtb").write_bytes(blob)
            return tool.names_in(folder)

    def test_names_come_from_the_map(self):
        names, readers = self.look(make_map(compatible=b"apple,j1-fp\0apple,mesa-fingerprint\0",
                                            firmware_name=b"apple/cal-x.bin\0apple/key-x.bin\0"))
        self.assertEqual(readers, 1)
        self.assertEqual(names, tool.DEFAULTS | {"apple/cal-x.bin", "apple/key-x.bin"})

    def test_a_reader_without_names_uses_the_drivers(self):
        self.assertEqual(self.look(make_map(compatible=b"apple,mesa-fingerprint\0")), (tool.DEFAULTS, 1))

    def test_other_parts_are_ignored(self):
        self.assertEqual(self.look(make_map(compatible=b"apple,wifi\0", firmware_name=b"x/y\0")), (tool.DEFAULTS, 0))

    def test_a_name_that_leaves_the_folder_is_refused(self):
        with self.assertRaises(ValueError):
            self.look(make_map(compatible=b"apple,mesa-fingerprint\0", firmware_name=b"apple/../../etc/x.bin\0"))


if __name__ == "__main__":
    unittest.main()
