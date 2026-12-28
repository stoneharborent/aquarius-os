#!/usr/bin/python3
"""Tests for our name on Aurora's game tools. Needs nothing but python3 and bash."""
import importlib.machinery
import importlib.util
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
NAME = ROOT / "mac_files/system/usr/libexec/aquarius-mac-proton-name"
LOADER = importlib.machinery.SourceFileLoader("names", str(ROOT / "build_files/mac-games-name.py"))
names = importlib.util.module_from_spec(importlib.util.spec_from_loader("names", LOADER))
LOADER.exec_module(names)

VDF = ('"compatibilitytools"\n{\n  "compat_tools"\n  {\n    "Aurora-Proton11-9" // Internal name\n    {\n'
       '      "install_path" "."\n      "display_name" "Aurora-Proton11-9"\n    }\n  }\n}\n')


class Names(unittest.TestCase):
    def test_steam_shows_our_name_and_keeps_the_other(self):
        with tempfile.TemporaryDirectory() as folder:
            vdf = pathlib.Path(folder) / "compatibilitytool.vdf"
            vdf.write_text(VDF)
            for _ in range(2):  # the second start must change nothing
                subprocess.run([str(NAME), folder], check=True)
                self.assertEqual(vdf.read_text(), VDF.replace(
                    '"display_name" "Aurora-Proton11-9"', '"display_name" "Miracle Proton 11-9"'))
            self.assertEqual([p.name for p in pathlib.Path(folder).iterdir()], [vdf.name])

    def test_the_window_keeps_its_marker(self):
        old = ('APP_ID = "org.aurorasilicon.Play"\nMARKER = "# Managed by Aurora Play"\n'
               'title="Aurora Play" "native Proton games"\n')
        self.assertEqual(names.games(old), 'APP_ID = "org.miracleos.Games"\nMARKER = "# Managed by Aurora Play"\n'
                         'title="Miracle Games" "Miracle Proton games"\n')

    def test_a_changed_file_stops_the_build(self):
        with self.assertRaises(SystemExit):
            names.games("something else")

    def test_preparing_still_answers_with_the_folder_and_still_fails(self):
        script = names.prepare('set -euo pipefail\nexec python3 "$source/prepare-proton.py" "$source"\n')
        with tempfile.TemporaryDirectory() as folder:
            tool = pathlib.Path(folder) / "prepare-proton.py"
            for code, want in (("print('/some/tool')", (0, "/some/tool\n")), ("raise SystemExit(1)", (1, ""))):
                tool.write_text(code)
                done = subprocess.run(["bash", "-c", f'source="{folder}"\n{script}'], capture_output=True, text=True)
                self.assertEqual((done.returncode, done.stdout), want)


if __name__ == "__main__":
    unittest.main()
