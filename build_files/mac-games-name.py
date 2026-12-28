#!/usr/bin/python3
"""Put our name on what people see of Aurora's game tools. Used by 68-mac-gaming.sh.

    mac-games-name.py LAUNCHER_FOLDER PROTON_FOLDER

Three of Aurora's files are changed after its packages are installed:

    bin/aurora-play     the window with your games becomes "Miracle Games"
    prepare-proton      our name for the Windows tool in Steam's own list
    prepare-proton.py   the messages the first time you open Steam

Only words change, plus one line in prepare-proton. If Aurora rewrites one of
these files and the words are gone, this stops the build instead of guessing.
Aurora's copyright lines stay, and so does "# Managed by Aurora Play": the
program knows its own files in a person's home folder by that line.
"""
import pathlib
import sys

MARKER = 'MARKER = "# Managed by Aurora Play"'
KEEP = "\0keep\0"


def swap(text, old, new, what):
    if old not in text:
        sys.exit(f"mac-games-name: {what}: '{old}' is not there any more. Aurora changed it, so look at it again.")
    return text.replace(old, new)


def games(text):
    text = swap(text, MARKER, KEEP, "aurora-play")
    text = swap(text, 'APP_ID = "org.aurorasilicon.Play"', 'APP_ID = "org.miracleos.Games"', "aurora-play")
    text = swap(text, "Aurora Play", "Miracle Games", "aurora-play")
    text = swap(text, "native Proton", "Miracle Proton", "aurora-play")
    return text.replace(KEEP, MARKER)


def prepare(text):
    return swap(text, 'exec python3 "$source/prepare-proton.py" "$source"\n',
                'tool=$(python3 "$source/prepare-proton.py" "$source")\n'
                '# MiracleOS: our name in Steam\'s list. Games run without it too.\n'
                '/usr/libexec/aquarius-mac-proton-name "$tool" || :\n'
                'printf \'%s\\n\' "$tool"\n', "prepare-proton")


def messages(text):
    what = "prepare-proton.py"
    text = swap(text, """report_progress(f"Downloading {manifest['archive_name']} for Aurora Proton…")""",
                'report_progress("Getting what Windows games need, about 620 MB. Steam opens when it is done.")', what)
    text = swap(text, "report_progress('Preparing the writable Aurora Proton tool…')",
                "report_progress('Setting it up. Steam opens in a moment.')", what)
    return swap(text, "'notify-send', 'Aurora Proton'", "'notify-send', 'Miracle Proton'", what)


def main():
    launcher, proton = map(pathlib.Path, sys.argv[1:])
    for path, change in ((launcher / "bin/aurora-play", games), (launcher / "prepare-proton", prepare),
                         (proton / "prepare-proton.py", messages)):
        # Written in place, so the file keeps its permissions.
        path.write_text(change(path.read_text(encoding="utf-8")), encoding="utf-8")
        print("  our name in", path)


if __name__ == "__main__":
    main()
