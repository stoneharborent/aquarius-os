#!/usr/bin/env python3
"""Tests for aquarius-boot-map: does a Mac's start-up file suit its AquariusOS?

    python3 tests/test-boot-map.py [path to aquarius-boot-map]

The dangerous mistake is saying "nothing to do" when a restart would leave the
Mac unable to start, so that is what most of these are about. When Aurora's own
reader is installed (inside the image build), a made-up start-up file is also
read with it, which proves we still understand its layout.
"""

import importlib.machinery
import importlib.util
import os
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROGRAM = Path(sys.argv.pop(1)) if len(sys.argv) > 1 else (
    HERE.parent / "mac_files/system/usr/libexec/aquarius-boot-map")
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("boot_map", str(PROGRAM))
spec = importlib.util.spec_from_loader("boot_map", loader)
boot_map = importlib.util.module_from_spec(spec)
loader.exec_module(boot_map)

NEO = "apple,j700"


def tree(board, extra=b""):
    body = board.encode() + b"\0" + extra
    body += b"\0" * max(0, 40 - len(body))
    return b"\xd0\x0d\xfe\xed" + (len(body) + 8).to_bytes(4, "big") + body


class Judge(unittest.TestCase):
    def answer(self, stage2, kernel, running=1, installed=(1,)):
        return boot_map.judge(NEO, stage2, kernel, running, installed)

    def test_same_map(self):
        trees = [tree("apple,j873s"), tree(NEO)]
        self.assertEqual(self.answer(trees, trees), "current")

    def test_only_this_macs_map_counts(self):
        self.assertEqual(self.answer([tree("apple,j873s", b"old"), tree(NEO)],
                                     [tree("apple,j873s", b"new"), tree(NEO)]), "current")

    def test_older_map_same_number(self):
        self.assertEqual(self.answer([tree(NEO, b"old")], [tree(NEO, b"new")]), "older")

    def test_waiting_update_needs_newer_map(self):
        same = [tree(NEO)]
        self.assertEqual(self.answer(same, same, 1, (1, 2)), "refresh")

    def test_the_warning_survives_an_unreadable_start_up_file(self):
        self.assertEqual(self.answer([], [tree(NEO)], 1, (1, 2)), "refresh")

    def test_an_older_system_kept_for_going_back_is_fine(self):
        same = [tree(NEO)]
        self.assertEqual(self.answer(same, same, 2, (1, 2)), "current")

    def test_no_map_is_never_good_news(self):
        self.assertEqual(self.answer([], [tree(NEO)]), "unknown")
        self.assertEqual(self.answer([tree(NEO)], []), "unknown")

    def test_a_longer_board_name_is_not_this_mac(self):
        self.assertEqual(self.answer([tree("apple,j700x")], [tree(NEO)]), "unknown")

    def test_every_answer_has_words(self):
        self.assertEqual(set(boot_map.MESSAGES), {"current", "older", "refresh", "unknown"})


class Disk(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.root = Path(self.folder.name)

    def test_abi_number(self):
        self.assertEqual(boot_map.abi(self.root), 1)
        (self.root / "dtb-abi").write_text("3\n")
        self.assertEqual(boot_map.abi(self.root), 3)
        (self.root / "dtb-abi").write_text("three\n")
        with self.assertRaises(ValueError):
            boot_map.abi(self.root)

    def test_every_installed_system_is_found(self):
        for name in ("aaa.0", "bbb.0"):
            folder = self.root / "ostree/deploy/default/deploy" / name / "usr/lib/modules/7.3"
            folder.mkdir(parents=True)
            (folder / "vmlinuz").touch()
        self.assertEqual(len(boot_map.installed_kernels(self.root)), 2)

    def test_partition(self):
        chosen = self.root / "proc/device-tree/chosen"
        chosen.mkdir(parents=True)
        with self.assertRaises(RuntimeError):
            boot_map.esp_partition(self.root)
        value = "ABCDEF01-2345-6789-abcd-ef0123456789"
        (chosen / "asahi,efi-system-partition").write_bytes(value.encode() + b"\0")
        self.assertEqual(boot_map.esp_partition(self.root), value.lower())
        (chosen / "aurora,efi-system-partition").write_bytes(b"/dev/sda1; rm\0")
        self.assertEqual(boot_map.esp_partition(self.root), value.lower())


@unittest.skipUnless((Path(boot_map.AURORA) / "bootchain.py").is_file(),
                     "Aurora's own reader is not on this computer")
class WithAurora(unittest.TestCase):
    def setUp(self):
        sys.path.insert(0, boot_map.AURORA)
        import bootchain
        self.bootchain = bootchain

    def test_reads_a_start_up_file(self):
        trees = [tree("apple,j873s"), tree(NEO)]
        image = b"program" * 100 + b"".join(trees) + b"\x1f\x8b" + b"\0" * 64
        self.assertEqual(self.bootchain.stage2_dtbs(image), trees)

    def test_knows_the_mac(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "proc/device-tree/compatible"
            path.parent.mkdir(parents=True)
            path.write_bytes(b"apple,j700\0apple,t8140\0apple,arm-platform\0")
            update = self.bootchain.Update(root=Path(folder), env={})
            self.assertEqual(update.board(), NEO)
            self.assertIsNone(update.ctxr_board())
            marker = Path(folder) / "usr/share/aura/monitor-free"
            marker.parent.mkdir(parents=True)
            marker.touch()
            self.assertEqual(update.ctxr_board(), NEO)


if __name__ == "__main__":
    os.environ.pop("PYTHONPATH", None)
    unittest.main(verbosity=2)
