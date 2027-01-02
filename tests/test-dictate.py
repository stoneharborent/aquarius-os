#!/usr/bin/env python3
"""Tests aquarius-dictate with stand-ins. Needs no Mac and no microphone.

    python3 tests/test-dictate.py

The stand-ins write down how they were called. The real listening program has
tests of its own, which run when it is compiled.
"""
import fcntl
import os
import pathlib
import subprocess
import tempfile
import time
import unittest

HERE = pathlib.Path(__file__).resolve().parent
INSTALLED = pathlib.Path("/usr/bin/aquarius-dictate")
TOOL = INSTALLED if INSTALLED.exists() else HERE.parent / "mac_files/system/usr/bin/aquarius-dictate"
# Keeps its phase in a file. No file means that the service isn't running.
LISTENER = """#!/bin/sh
echo "listener $*" >> "$T/calls"
[ -e "$T/phase" ] || { echo '{"phase":"stopped"}'; exit 3; }
case "$1" in
    status) echo "{\\"phase\\":\\"$(cat "$T/phase")\\"}" ;;
    start) [ ! -e "$T/no-microphone" ] || { echo "error: no microphone" >&2; exit 1; }
           echo recording > "$T/phase" ;;
    cancel) echo idle > "$T/phase" ;;
    stop) echo idle > "$T/phase"; [ -s "$T/speech" ] || exit 4; cat "$T/speech" ;;
esac
"""
SYSTEMCTL = '#!/bin/sh\necho "systemctl $*" >> "$T/calls"\n[ -e "$T/broken" ] || echo idle > "$T/phase"\n'
TYPIST = '#!/bin/sh\n[ ! -e "$T/refused" ] || exit 1\nfor last; do :; done\nprintf %s "$last" > "$T/typed"\n'
WL_COPY = '#!/bin/sh\n[ ! -e "$T/no-clipboard" ] || exit 1\ncat > "$T/clipboard"\n'
NOTIFY = '#!/bin/sh\necho "notify $*" >> "$T/calls"\necho 7\n'


class Dictate(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.here = pathlib.Path(folder.name)
        for name, text in {"listener": LISTENER, "typist": TYPIST, "systemctl": SYSTEMCTL,
                           "wl-copy": WL_COPY, "notify-send": NOTIFY}.items():
            (self.here / name).write_text(text)
            (self.here / name).chmod(0o755)
        self.put("accel0", "")

    def put(self, name, text="x"):
        (self.here / name).write_text(text)

    def get(self, name):
        path = self.here / name
        return path.read_text().strip() if path.exists() else None

    def press(self, *words, held=False):
        if not held:  # the fingers have left the keys for long enough
            (self.here / "aquarius-dictate.pressed").unlink(missing_ok=True)
        return subprocess.run(
            ["python3", "-B", str(TOOL), *words], capture_output=True, text=True, check=False, timeout=60,
            env={"PATH": f"{self.here}:/usr/bin:/bin", "T": str(self.here), "XDG_RUNTIME_DIR": str(self.here),
                 "AQ_DICTATE_LISTENER": str(self.here / "listener"), "AQ_DICTATE_TYPIST": str(self.here / "typist"),
                 "AQ_DICTATE_ENGINE": str(self.here / "accel*")})

    def test_two_presses_type_the_words(self):
        self.put("speech", "Don't cut; it's -- café time.")
        first = self.press()
        self.assertEqual(first.returncode, 0, first.stderr)
        self.assertIn("Listening", first.stdout)
        self.assertIn("systemctl --user start aquarius-dictate.service", self.get("calls"))
        self.assertEqual(self.get("phase"), "recording")
        second = self.press()
        self.assertEqual(second.returncode, 0, second.stderr)
        self.assertEqual(self.get("typed"), "Don't cut; it's -- café time.")
        self.assertIsNone(self.get("clipboard"), "the clipboard was touched without need")
        self.assertIn("--replace-id=7", self.get("calls"))

    def test_words_that_look_like_an_option(self):
        self.put("phase", "recording")
        self.put("speech", "--help me")
        self.assertEqual(self.press().returncode, 0)
        self.assertEqual(self.get("typed"), "--help me")

    def test_silence_types_nothing(self):
        self.put("phase", "recording")
        answer = self.press()
        self.assertEqual(answer.returncode, 0)
        self.assertIn("No words heard", answer.stdout)
        self.assertIsNone(self.get("typed"))

    def test_no_permission_to_type_leaves_them_on_the_clipboard(self):
        self.put("phase", "recording")
        self.put("speech", "take two")
        self.put("refused")
        answer = self.press()
        self.assertEqual(self.get("clipboard"), "take two")
        self.assertIn("clipboard", answer.stdout)

    def test_the_words_are_never_just_gone(self):
        self.put("phase", "recording")
        self.put("speech", "take three")
        self.put("refused")
        self.put("no-clipboard")
        answer = self.press()
        self.assertEqual(answer.returncode, 1)
        self.assertIn("take three", answer.stdout)

    def test_no_neural_engine(self):
        (self.here / "accel0").unlink()
        answer = self.press()
        self.assertEqual(answer.returncode, 1)
        self.assertIn("Neural Engine", answer.stdout)
        self.assertEqual(self.press("--check").returncode, 1)

    def test_a_service_that_does_not_start(self):
        self.put("broken")
        answer = self.press()
        self.assertEqual(answer.returncode, 1)
        self.assertIn("doesn't answer", answer.stdout)

    def test_a_microphone_that_does_not_work(self):
        self.put("phase", "idle")
        self.put("no-microphone")
        answer = self.press()
        self.assertEqual(answer.returncode, 1)
        self.assertIn("no microphone", answer.stdout)

    def test_an_extra_press_does_nothing(self):
        self.put("phase", "idle")
        with open(self.here / "aquarius-dictate.lock", "w", encoding="utf-8") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            self.assertEqual(self.press().returncode, 0)
        self.assertEqual(self.get("phase"), "idle")
        self.put("phase", "transcribing")
        self.assertEqual(self.press().returncode, 0)
        self.assertEqual(self.get("phase"), "transcribing")

    def test_a_key_held_down_is_one_press(self):
        self.put("speech", "take four")
        self.assertEqual(self.press().returncode, 0)
        for _ in range(5):
            self.assertEqual(self.press(held=True).returncode, 0)
        self.assertEqual(self.get("phase"), "recording")
        time.sleep(0.8)
        self.press(held=True)
        self.assertEqual(self.get("typed"), "take four")

    def test_cancel(self):
        self.put("phase", "recording")
        self.assertEqual(self.press("--cancel").returncode, 0)
        self.assertEqual(self.get("phase"), "idle")
        self.assertIsNone(self.get("typed"))

    def test_check(self):
        answer = self.press("--check")
        self.assertEqual(answer.returncode, 0, answer.stdout)
        self.assertNotIn("listener start", self.get("calls"))


if __name__ == "__main__":
    os.umask(0o077)
    unittest.main()
