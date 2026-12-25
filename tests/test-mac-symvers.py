#!/usr/bin/env python3
"""Tests for mac-symvers.py, with a small made-up kernel.

    python3 tests/test-mac-symvers.py

A wrong answer here would make NVIDIA's driver compile for a kernel that does
not exist, so the script must also refuse a layout it does not know.
"""

import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / 'build_files' / 'mac-symvers.py'
BASE = 0xffff800080000000
TABLE, FLAGS, TEXT = 128, 256, 512


def kernel(folder, offers, spare=0):
    """Write a kernel image that offers (name, gpl, namespace) things."""
    image = bytearray(4096)
    image[56:60] = b'ARM\x64'
    marks = {'_text': BASE, '__start___ksymtab': BASE + TABLE,
             '__stop___ksymtab': BASE + TABLE + 12 * len(offers) + spare,
             '__start___kflagstab': BASE + FLAGS,
             '__stop___kflagstab': BASE + FLAGS + len(offers)}
    text = TEXT
    for number, (name, gpl, namespace) in enumerate(offers):
        at = TABLE + 12 * number
        marks[f'__ksymtab_{name}'] = BASE + at
        image[FLAGS + number] = gpl
        for field, word in ((4, name), (8, namespace)):
            struct.pack_into('<i', image, at + field, text - at - field)
            image[text:text + len(word) + 1] = word.encode() + b'\0'
            text += len(word) + 1
    (folder / 'vmlinuz').write_bytes(image)
    (folder / 'System.map').write_text(''.join(f'{v:016x} T {k}\n' for k, v in marks.items()))


class Symvers(unittest.TestCase):
    def run_on(self, *args, **more):
        with tempfile.TemporaryDirectory() as folder:
            kernel(Path(folder), *args, **more)
            return subprocess.run([sys.executable, SCRIPT, folder], capture_output=True, text=True)

    def test_reads_what_the_kernel_offers(self):
        result = self.run_on([('ioremap', 0, ''), ('vmap_pfn', 1, ''), ('dma_buf_get', 0, 'DMA_BUF')])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.splitlines(), [
            '0x00000000\tioremap\tvmlinux\tEXPORT_SYMBOL\t',
            '0x00000000\tvmap_pfn\tvmlinux\tEXPORT_SYMBOL_GPL\t',
            '0x00000000\tdma_buf_get\tvmlinux\tEXPORT_SYMBOL\tDMA_BUF',
        ])

    def test_refuses_a_layout_it_does_not_know(self):
        result = self.run_on([('ioremap', 0, '')], spare=12)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, '')


if __name__ == '__main__':
    unittest.main()
