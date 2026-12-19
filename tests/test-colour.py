#!/usr/bin/python3
"""`aq colour` picks the right screen and resets only what a person added.

Plain English: a pretend colour service with two pretend screens stands in for
colord, so this runs anywhere — no screen, no colord, no D-Bus.

    python3 tests/test-colour.py                         (the repo copy)
    python3 tests/test-colour.py /usr/libexec/aquarius-colour

Step 85 of the build runs it against the copy in the finished image.
"""
import contextlib
import importlib.machinery
import importlib.util
import io
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
TARGET = Path(sys.argv.pop(1)) if len(sys.argv) > 1 and not sys.argv[1].startswith("-") \
    else ROOT / "system_files/usr/libexec/aquarius-colour"
loader = importlib.machinery.SourceFileLoader("aq_colour", str(TARGET))
spec = importlib.util.spec_from_loader(loader.name, loader)
colour = importlib.util.module_from_spec(spec)
loader.exec_module(colour)


def prof(path, title, automatic=False):
    return {"path": path, "title": title, "filename": f"/x/{title}.icc", "automatic": automatic}


class FakeColord:
    """Two screens: a ProArt grading monitor and the laptop panel."""
    log = []

    def __init__(self):
        FakeColord.log = []
        self.edid1 = prof("/p/edid1", "ProArt PA32UCX (automatic)", automatic=True)
        self.mine = prof("/p/mine", "ProArt calibrated 2026-12")
        self.edid2 = prof("/p/edid2", "Built-in panel", automatic=True)
        self.screens = [
            {"path": "/d/1", "id": "xrandr-ASUS-ProArt PA32UCX-123", "vendor": "ASUS",
             "model": "ProArt PA32UCX", "profiles": [self.mine, self.edid1]},
            {"path": "/d/2", "id": "xrandr-eDP-1", "vendor": "", "model": "", "profiles": [self.edid2]},
        ]

    def displays(self):
        return self.screens

    def import_profile(self, filename):
        FakeColord.log.append(("import", filename))
        return prof("/p/new", "New profile")

    def assign(self, display, profile):
        FakeColord.log.append(("assign", display["path"], profile["path"]))

    def remove(self, display, profile):
        FakeColord.log.append(("remove", display["path"], profile["path"]))

    def make_default(self, display, profile):
        FakeColord.log.append(("default", display["path"], profile["path"]))


def run(argv):
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        rc = colour.main(argv, backend=FakeColord)
    return rc, out.getvalue(), err.getvalue()


def icc_file(folder, good=True):
    f = Path(folder) / ("grading.icc" if good else "notes.icc")
    f.write_bytes(b"\0" * 36 + (b"acsp" if good else b"nope") + b"\0" * 100)
    return str(f)


class Choosing(unittest.TestCase):
    def setUp(self):
        self.screens = FakeColord().screens

    def test_by_number_and_by_name(self):
        self.assertEqual(colour.choose(self.screens, "2")["path"], "/d/2")
        self.assertEqual(colour.choose(self.screens, "proart")["path"], "/d/1")
        self.assertEqual(colour.choose(self.screens, "eDP")["path"], "/d/2")

    def test_two_screens_and_no_choice_is_a_question_not_a_guess(self):
        with self.assertRaises(colour.ColourError) as e:
            colour.choose(self.screens, None)
        self.assertIn("more than one screen", str(e.exception))

    def test_one_screen_needs_no_choice(self):
        self.assertEqual(colour.choose(self.screens[:1], None)["path"], "/d/1")

    def test_bad_choices(self):
        for wanted in ("3", "0", "Samsung"):
            with self.assertRaises(colour.ColourError):
                colour.choose(self.screens, wanted)
        with self.assertRaises(colour.ColourError):
            colour.choose([], "1")

    def test_unnamed_screen_falls_back_to_its_id(self):
        self.assertEqual(colour.display_name(self.screens[1]), "xrandr-eDP-1")


class Commands(unittest.TestCase):
    def test_list(self):
        rc, out, _ = run(["list"])
        self.assertEqual(rc, 0)
        self.assertIn("1. ASUS ProArt PA32UCX", out)
        self.assertIn("using: ProArt calibrated 2026-12 (your profile)", out)
        self.assertIn("using: Built-in panel (automatic, from the screen itself)", out)
        self.assertEqual(run([])[1], out, "no arguments means list")

    def test_import_assigns_to_the_named_screen(self):
        with tempfile.TemporaryDirectory() as d:
            f = icc_file(d)
            rc, out, err = run(["import", f, "ProArt"])
        self.assertEqual(rc, 0, err)
        self.assertEqual(FakeColord.log, [("import", f), ("assign", "/d/1", "/p/new")])
        self.assertIn("now uses", out)

    def test_import_refuses_a_file_that_is_not_a_profile(self):
        with tempfile.TemporaryDirectory() as d:
            rc, _, err = run(["import", icc_file(d, good=False), "1"])
        self.assertEqual(rc, 1)
        self.assertIn("not a colour profile", err)
        self.assertEqual(FakeColord.log, [])

    def test_import_missing_file(self):
        rc, _, err = run(["import", "/nonexistent/x.icc", "1"])
        self.assertEqual(rc, 1)
        self.assertIn("Cannot read", err)

    def test_import_with_two_screens_asks_which(self):
        with tempfile.TemporaryDirectory() as d:
            rc, _, err = run(["import", icc_file(d)])
        self.assertEqual(rc, 1)
        self.assertIn("1. ASUS ProArt PA32UCX", err)
        self.assertEqual(FakeColord.log, [], "nothing may be imported before a screen is chosen")

    def test_reset_removes_only_added_profiles_and_restores_automatic(self):
        rc, out, _ = run(["reset", "1"])
        self.assertEqual(rc, 0)
        self.assertEqual(FakeColord.log, [("remove", "/d/1", "/p/mine"), ("default", "/d/1", "/p/edid1")])
        self.assertIn("back on its own automatic profile", out)

    def test_reset_when_nothing_was_added(self):
        rc, out, _ = run(["reset", "2"])
        self.assertEqual(rc, 0)
        self.assertNotIn(("remove", "/d/2", "/p/edid2"), FakeColord.log)
        self.assertIn("Nothing changed", out)

    def test_unknown_command_and_help(self):
        self.assertEqual(run(["paint"])[0], 1)
        rc, out, _ = run(["--help"])
        self.assertEqual(rc, 0)
        self.assertIn("aq colour import FILE.icc", out)


if __name__ == "__main__":
    unittest.main(verbosity=2)
