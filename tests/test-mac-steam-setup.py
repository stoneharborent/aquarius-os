#!/usr/bin/python3
"""Tests for opening Game Mode like Steam, not like a Steam Machine. Needs nothing but python3."""
import os
import pathlib
import subprocess
import tempfile
import unittest

PROGRAM = pathlib.Path(__file__).resolve().parents[1] / "mac_files/system/usr/libexec/aquarius-mac-steam-setup"


def registry(inside):
    # HKLM has a "Steam" too, and it must be left alone.
    return ('"Registry"\n{\n\t"HKLM"\n\t{\n\t\t"Software"\n\t\t{\n\t\t\t"Valve"\n\t\t\t{\n\t\t\t\t"Steam"\n\t\t\t\t{\n'
            '\t\t\t\t\t"SteamPID"\t\t"0"\n\t\t\t\t}\n\t\t\t}\n\t\t}\n\t}\n\t"HKCU"\n\t{\n\t\t"Software"\n\t\t{\n'
            '\t\t\t"Valve"\n\t\t\t{\n\t\t\t\t"Steam"\n\t\t\t\t{' + inside +
            '\n\t\t\t\t\t"language"\t\t"english"\n\t\t\t\t\t"Apps"\n\t\t\t\t\t{\n\t\t\t\t\t\t"10"\n\t\t\t\t\t\t{\n'
            '\t\t\t\t\t\t\t"name"\t\t"A \\"quoted\\" { name"\n\t\t\t\t\t\t}\n\t\t\t\t\t}\n'
            '\t\t\t\t}\n\t\t\t}\n\t\t}\n\t}\n}\n')


def marks(first, second):
    return f'\n\t\t\t\t\t"CompletedOOBE"\t\t"{first}"\n\t\t\t\t\t"CompletedOOBEStage1"\t\t"{second}"'


class SteamSetup(unittest.TestCase):
    def run_on(self, text):
        with tempfile.TemporaryDirectory() as home:
            path = pathlib.Path(home) / ".steam/registry.vdf"
            path.parent.mkdir()
            if text is not None:
                path.write_text(text)
                path.chmod(0o600)
            for _ in range(2):  # the second time must change nothing
                subprocess.run([str(PROGRAM)], env={**os.environ, "HOME": home}, check=True, capture_output=True)
            if text is None:
                return list(path.parent.iterdir())
            self.assertEqual([path], list(path.parent.iterdir()))
            self.assertEqual(path.stat().st_mode & 0o777, 0o600)
            return path.read_text()

    def test_no_marks_yet(self):
        self.assertEqual(self.run_on(registry("")), registry(marks(1, 1)))

    def test_marks_that_say_no(self):
        self.assertEqual(self.run_on(registry(marks(0, 0))), registry(marks(1, 1)))

    def test_only_the_first_part_done(self):
        only = '\n\t\t\t\t\t"CompletedOOBEStage1"\t\t"1"'
        self.assertEqual(self.run_on(registry(only)), registry('\n\t\t\t\t\t"CompletedOOBE"\t\t"1"' + only))

    def test_already_done(self):
        self.assertEqual(self.run_on(registry(marks(1, 1))), registry(marks(1, 1)))

    def test_a_file_it_does_not_understand_stays(self):
        for text in ("", "hello", '"Registry"\n{\n}\n', registry("").split('"Apps"')[0]):  # the last one is cut off inside Steam's part
            self.assertEqual(self.run_on(text), text)

    def test_steam_was_never_opened(self):
        self.assertEqual(self.run_on(None), [])

    def films(self, there, chosen=None):
        with tempfile.TemporaryDirectory() as home:
            # Steam's own signpost; Aurora's Steam is not in ~/.local/share/Steam.
            steam = pathlib.Path(home) / "wherever/Steam"
            place = steam / "config/uioverrides/movies/steam_os_startup.webm"
            (steam / "steamui/movies").mkdir(parents=True)
            (pathlib.Path(home) / ".steam").mkdir()
            (pathlib.Path(home) / ".steam/root").symlink_to(steam)
            if there:
                (steam / "steamui/movies/bigpicture_startup.webm").write_bytes(b"Steam logo")
            if chosen:
                place.parent.mkdir(parents=True)
                place.write_bytes(chosen)
            for _ in range(2):
                subprocess.run([str(PROGRAM)], env={**os.environ, "HOME": home}, check=True, capture_output=True)
            return {file.name: file.read_bytes() for file in (steam / "config").rglob("*") if file.is_file()}

    def test_the_film_at_the_start_is_steams_logo(self):
        self.assertEqual(self.films(True), {"steam_os_startup.webm": b"Steam logo"})

    def test_a_film_that_is_already_there_stays(self):
        self.assertEqual(self.films(True, b"mine"), {"steam_os_startup.webm": b"mine"})

    def test_steam_has_no_such_film(self):
        self.assertEqual(self.films(False), {})


if __name__ == "__main__":
    unittest.main()
