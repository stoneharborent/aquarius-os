#!/usr/bin/env python3
"""Tests aquarius-prores with real, tiny videos. Needs ffmpeg, not a Mac.

    python3 tests/test-prores.py

There is no ProRes engine on a build machine, so a stand-in plays its part:
an ordinary ffmpeg that is told to use the processor's ProRes maker instead.
"""
import pathlib
import subprocess
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
INSTALLED = pathlib.Path("/usr/bin/aquarius-prores")
TOOL = INSTALLED if INSTALLED.exists() else HERE.parent / "mac_files/system/usr/bin/aquarius-prores"
# Passes everything on, with the engine's own words swapped for ordinary ones.
STAND_IN = """#!/usr/bin/env python3
import os, sys
swap = {"prores_v4l2m2m": "prores_ks", "format=p216le": "format=yuv422p10le"}
os.execvp("ffmpeg", ["ffmpeg", *(swap.get(a, a) for a in sys.argv[1:])])
"""
# Passes the one-second test, then gives up on every real clip.
GIVES_UP = "#!/bin/sh\ncase \"$*\" in *lavfi*) exit 0 ;; esac\nexit 1\n"


class ProRes(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.here = pathlib.Path(folder.name)
        self.clip = self.here / "my clip.mp4"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i", "testsrc2=size=320x240:rate=25",
                        "-f", "lavfi", "-i", "sine", "-t", "1", "-c:v", "mpeg4", "-c:a", "aac", str(self.clip)], check=True)
        self.before = self.clip.read_bytes()

    def engine(self, text):
        path = self.here / "engine"
        path.write_text(text)
        path.chmod(0o755)
        return str(path)

    def run_tool(self, *words, engine="/nowhere"):
        answer = subprocess.run(["python3", "-B", str(TOOL), *map(str, words)], capture_output=True, text=True,
                                env={"PATH": "/usr/local/bin:/usr/bin:/bin", "AQ_PRORES_ENGINE": engine}, check=False)
        self.assertEqual(self.clip.read_bytes(), self.before, "the original changed")
        self.assertEqual(list(self.here.glob(".*.part")), [], "a half-made file was left behind")
        return answer

    def streams(self, path):
        return subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=codec_name,codec_tag_string",
                               "-of", "csv=p=0", str(path)], capture_output=True, text=True, check=True).stdout.split()

    def test_the_engine_makes_it(self):
        answer = self.run_tool(self.clip, engine=self.engine(STAND_IN))
        self.assertEqual(answer.returncode, 0, answer.stderr)
        self.assertNotIn("processor", answer.stdout)
        self.assertEqual(self.streams(self.here / "my clip ProRes HQ.mov"), ["prores,apch", "pcm_s24le,in24"])

    def test_no_engine_uses_the_processor_and_says_so(self):
        answer = self.run_tool("--type", "proxy", self.clip)
        self.assertEqual(answer.returncode, 0, answer.stderr)
        self.assertIn("processor", answer.stdout)
        self.assertEqual(self.streams(self.here / "my clip ProRes Proxy.mov")[0], "prores,apco")

    def test_a_clip_the_engine_cannot_do(self):
        answer = self.run_tool(self.clip, engine=self.engine(GIVES_UP))
        self.assertEqual(answer.returncode, 0, answer.stderr)
        self.assertIn("could not do this one", answer.stdout)
        self.assertTrue((self.here / "my clip ProRes HQ.mov").exists())

    def test_never_replaces_a_file(self):
        there = self.here / "my clip ProRes HQ.mov"
        there.write_text("mine")
        self.assertEqual(self.run_tool("--processor", self.clip).returncode, 1)
        self.assertEqual(there.read_text(), "mine")

    def test_not_a_video(self):
        note = self.here / "note.txt"
        note.write_text("hello")
        self.assertEqual(self.run_tool("--processor", note).returncode, 1)
        self.assertEqual(sorted(p.name for p in self.here.glob("*.mov")), [])

    def test_check(self):
        self.assertEqual(self.run_tool("--check").returncode, 1)
        self.assertEqual(self.run_tool("--check", engine=self.engine(STAND_IN)).returncode, 0)


if __name__ == "__main__":
    unittest.main()
