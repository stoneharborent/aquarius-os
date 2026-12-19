#!/usr/bin/python3
"""The RED (.R3D) thumbnailer tries REDline, then a proxy, then gives up.

Plain English: this builds a pretend home folder, a pretend REDline and a
pretend ffmpeg (tiny scripts that write down that they were called and make a
1-pixel picture), and a pretend RED card. Then it checks the thumbnailer asks
them in the documented order and files its pictures where Files looks.
No real REDline, ffmpeg or clip is needed.

    python3 tests/test-r3d-thumbnailer.py                       (the repo copy)
    python3 tests/test-r3d-thumbnailer.py /usr/libexec/aquarius-r3d-thumbnailer

Step 85 of the build runs it against the copy in the finished image.
"""
import hashlib
import importlib.machinery
import importlib.util
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
import zlib

ROOT = Path(__file__).resolve().parents[1]
TARGET = Path(sys.argv.pop(1)) if len(sys.argv) > 1 and not sys.argv[1].startswith("-") \
    else ROOT / "system_files/usr/libexec/aquarius-r3d-thumbnailer"
loader = importlib.machinery.SourceFileLoader("r3d_thumb", str(TARGET))
spec = importlib.util.spec_from_loader(loader.name, loader)
thumb = importlib.util.module_from_spec(spec)
loader.exec_module(thumb)


def tiny_png():
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body) & 0xFFFFFFFF)
    ihdr = struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr)
            + chunk(b"IDAT", zlib.compress(b"\x00\x00\x00\x00")) + chunk(b"IEND", b""))


FAKE_FFMPEG = r'''#!%PY%
import os, sys
with open(os.environ["AQ_TEST_LOG"], "a") as log:
    log.write("ffmpeg " + sys.argv[sys.argv.index("-i") + 1] + "\n")
if os.environ.get("AQ_TEST_FFMPEG_FAILS") == "1":
    sys.exit(1)
open(sys.argv[-1], "wb").write(bytes.fromhex("%s"))
'''.replace("%s", tiny_png().hex()).replace("%PY%", sys.executable)

FAKE_REDLINE = r'''#!%PY%
import os, sys
a = sys.argv
with open(os.environ["AQ_TEST_LOG"], "a") as log:
    log.write("redline " + a[a.index("--i") + 1] + " " + " ".join(a[a.index("--format"):]) + "\n")
if os.environ.get("AQ_TEST_REDLINE_FAILS") != "1":
    open(os.path.join(a[a.index("--outDir") + 1], a[a.index("--o") + 1] + ".000000.tif"), "wb").write(b"TIFF")
'''.replace("%PY%", sys.executable)


class Lookup(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.home = self.base / "home"
        self.bin = self.base / "bin"
        self.bin.mkdir()
        (self.home / ".local/bin").mkdir(parents=True)
        self.log = self.base / "calls.log"
        self.log.write_text("")
        self._write(self.bin / "ffmpeg", FAKE_FFMPEG)
        self.old_env = dict(os.environ)
        os.environ.update(HOME=str(self.home), PATH=str(self.bin), AQ_TEST_LOG=str(self.log))
        for k in ("XDG_CACHE_HOME", "XDG_CONFIG_HOME", "AQ_TEST_REDLINE_FAILS", "AQ_TEST_FFMPEG_FAILS"):
            os.environ.pop(k, None)
        # A RED card, the way a Komodo-X writes it.
        self.rdc = self.base / "card/A001_0101AB.RDM/A001_C003_0101XY.RDC"
        self.rdc.mkdir(parents=True)
        self.clip = self.rdc / "A001_C003_0101XY_001.R3D"
        self.clip.write_bytes(b"\0\0\0\0RED2")

    def tearDown(self):
        os.environ.clear()
        os.environ.update(self.old_env)
        self.tmp.cleanup()

    @staticmethod
    def _write(path, text):
        path.write_text(text)
        path.chmod(0o755)

    def calls(self):
        return [ln for ln in self.log.read_text().splitlines() if ln]

    def run_thumb(self):
        out = self.base / "out.png"
        if out.exists():
            out.unlink()
        rc = thumb.main(["-s", "128", str(self.clip), str(out)])
        return rc, out

    # --- the order --------------------------------------------------------
    def test_nothing_installed_and_no_proxy_gives_up(self):
        rc, out = self.run_thumb()
        self.assertEqual(rc, 1)
        self.assertFalse(out.exists())
        self.assertEqual(self.calls(), [])

    def test_redline_in_local_bin_comes_first_even_with_a_proxy(self):
        self._write(self.home / ".local/bin/REDline", FAKE_REDLINE)
        (self.rdc / "A001_C003_0101XY.mov").write_bytes(b"proxy")
        rc, out = self.run_thumb()
        self.assertEqual(rc, 0)
        self.assertTrue(out.read_bytes().startswith(b"\x89PNG"))
        calls = self.calls()
        self.assertTrue(calls[0].startswith(f"redline {self.clip} --format 1"), calls)
        self.assertTrue(calls[1].startswith("ffmpeg ") and calls[1].endswith(".tif"), calls)
        self.assertEqual(len(calls), 2, "the proxy must not be touched when REDline worked")

    def test_redline_on_path_wins_over_local_bin(self):
        self._write(self.bin / "REDline", FAKE_REDLINE)
        self._write(self.home / ".local/bin/REDline", "#!/bin/sh\nexit 1\n")
        self.assertEqual(thumb.find_redline(), str(self.bin / "REDline"))

    def test_redline_under_local_share_red(self):
        deep = self.home / ".local/share/red/REDline_Build_65/bin"
        deep.mkdir(parents=True)
        self._write(deep / "REDline", FAKE_REDLINE)
        self.assertEqual(thumb.find_redline(), str(deep / "REDline"))

    def test_redline_that_fails_falls_through_to_the_proxy(self):
        self._write(self.home / ".local/bin/REDline", FAKE_REDLINE)
        os.environ["AQ_TEST_REDLINE_FAILS"] = "1"
        proxy = self.rdc / "A001_C003_0101XY.MOV"
        proxy.write_bytes(b"proxy")
        rc, out = self.run_thumb()
        self.assertEqual(rc, 0)
        calls = self.calls()
        self.assertTrue(calls[0].startswith("redline "))
        self.assertEqual(calls[1], f"ffmpeg {proxy}")

    def test_proxy_beside_clip_with_segment_number(self):
        proxy = self.rdc / "A001_C003_0101XY_001.mp4"
        proxy.write_bytes(b"proxy")
        self.assertEqual(thumb.find_proxy(str(self.clip)), str(proxy))

    def test_proxy_in_proxy_folder_next_to_the_reel(self):
        folder = self.base / "card/Proxy"
        folder.mkdir()
        proxy = folder / "A001_C003_0101XY_proxy.mov"
        proxy.write_bytes(b"proxy")
        self.assertEqual(thumb.find_proxy(str(self.clip)), str(proxy))
        rc, _ = self.run_thumb()
        self.assertEqual(rc, 0)
        self.assertEqual(self.calls(), [f"ffmpeg {proxy}"])

    def test_editor_ready_copy_is_a_proxy(self):
        er = self.base / "card/EditorReady/A001_0101AB.RDM/A001_C003_0101XY.RDC"
        er.mkdir(parents=True)
        proxy = er / "A001_C003_0101XY_001.mov"
        proxy.write_bytes(b"x")
        self.assertEqual(thumb.find_proxy(str(self.clip)), str(proxy))

    def test_nearest_proxy_wins(self):
        near = self.rdc / "A001_C003_0101XY.mov"
        near.write_bytes(b"x")
        (self.base / "card/Proxy").mkdir()
        (self.base / "card/Proxy/A001_C003_0101XY.mov").write_bytes(b"x")
        self.assertEqual(thumb.find_proxy(str(self.clip)), str(near))

    def test_unrelated_video_is_not_a_proxy(self):
        (self.rdc / "A001_C004_0101XY.mov").write_bytes(b"x")
        self.assertIsNone(thumb.find_proxy(str(self.clip)))

    def test_ffmpeg_failing_on_proxy_gives_up(self):
        (self.rdc / "A001_C003_0101XY.mov").write_bytes(b"x")
        os.environ["AQ_TEST_FFMPEG_FAILS"] = "1"
        rc, out = self.run_thumb()
        self.assertEqual(rc, 1)
        self.assertFalse(out.exists())

    def test_override_file_replaces_redline_arguments(self):
        self._write(self.home / ".local/bin/REDline", FAKE_REDLINE)
        cfg = self.home / ".config/aquarius"
        cfg.mkdir(parents=True)
        (cfg / "redline-args").write_text("# mine\n--format\n1\n--res\n8\n")
        self.run_thumb()
        self.assertEqual(self.calls()[0], f"redline {self.clip} --format 1 --res 8")

    def test_bad_arguments(self):
        self.assertEqual(thumb.main(["-s", "big", "a", "b"]), 2)
        self.assertEqual(thumb.main(["only-one"]), 2)

    # --- the cache Files reads ---------------------------------------------
    def test_cache_mode_files_pictures_where_files_looks(self):
        (self.rdc / "A001_C003_0101XY.mov").write_bytes(b"x")
        uri = thumb.file_uri(str(self.clip))
        name = hashlib.md5(uri.encode()).hexdigest() + ".png"
        failed = self.home / ".cache/thumbnails/fail/gnome-thumbnail-factory"
        failed.mkdir(parents=True)
        (failed / name).write_bytes(thumb.png_text_chunks(tiny_png(), [("Thumb::URI", uri)]))
        self.assertEqual(thumb.main(["--cache", str(self.base / "card")]), 0)
        for folder in thumb.CACHE_SIZES:
            data = (self.home / ".cache/thumbnails" / folder / name).read_bytes()
            text = thumb.png_text(data)
            self.assertEqual(text["Thumb::URI"], uri)
            self.assertEqual(text["Thumb::MTime"], str(int(self.clip.stat().st_mtime)))
        self.assertFalse((failed / name).exists(), "the old failure must be forgotten")

    def test_uri_matches_glib_spelling(self):
        self.assertEqual(thumb.file_uri("/a b/C#1 (x).R3D"), "file:///a%20b/C%231%20(x).R3D")

    def test_clear_failed_only_removes_r3d(self):
        failed = self.home / ".cache/thumbnails/fail/gnome-thumbnail-factory"
        failed.mkdir(parents=True)
        (failed / "a.png").write_bytes(thumb.png_text_chunks(tiny_png(), [("Thumb::URI", "file:///x/A%201.R3D")]))
        (failed / "b.png").write_bytes(thumb.png_text_chunks(tiny_png(), [("Thumb::URI", "file:///x/doc.pdf")]))
        self.assertEqual(thumb.clear_failed(), 1)
        self.assertFalse((failed / "a.png").exists())
        self.assertTrue((failed / "b.png").exists())

    def test_program_runs_as_a_program(self):
        env = dict(os.environ)
        r = subprocess.run([sys.executable, "-I", str(TARGET), "--which", str(self.clip)],
                           env=env, capture_output=True, text=True, check=False)
        self.assertEqual(r.returncode, 1, r.stderr)


if __name__ == "__main__":
    unittest.main(verbosity=2)
