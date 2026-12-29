"""Reading a card or a drive that may be dying, without losing anything quietly.

PLAIN ENGLISH
-------------
One bad spot on a memory card can take clips away, and most programs never hear of
it. Tried with 300 clips, on a card reader that Linux pretends to have:

  * **On a card in the FAT format** Linux jumps over the part of a folder that it can't
    read. 16 clips weren't in the folder any more, and `cp` and `rsync` both said that
    everything was fine.
  * **On a card in the exFAT format** the folder with all the clips could not be opened at
    all. A program that skips what it can't open says "nothing to copy here".

So this does three things:

  * ``walk`` goes through a folder and writes down everything that can't be read, instead
    of leaving it out. What could be read before the bad spot still counts.
  * ``reason`` says in words why something could not be read.
  * ``Notes`` looks into the system's own notes afterwards. Linux writes down every error of
    a drive, also the ones that no program is told about. That can't say WHICH clips are
    missing, only that this card can't be trusted.
"""

from __future__ import annotations

import errno
import json
import os
import re
import subprocess
import time
from collections.abc import Callable, Iterator
from pathlib import Path

#: What ``walk`` tells about something it could not read: the path, and the error.
Lost = Callable[[Path, OSError], None]

#: What the system noted before this program began isn't about what it reads.
_STARTED = int(time.time())


def walk(
    folder: Path, lost: Lost, skip: Callable[[str], bool] = lambda name: False
) -> Iterator[tuple[Path, list[str], list[str]]]:
    """Like ``os.walk``: each folder, with the names of the folders and the files in it, sorted.

    There are two differences. ``lost`` hears of every folder that can't be read, or not
    to its end. And in that second case, what was read until then is still given out,
    where os.walk forgets all of it. Folders can be taken out of the list, as with os.walk.
    Names for which ``skip`` says yes are left out, and links to folders, too.
    """
    folders: list[str] = []
    files: list[str] = []
    try:
        with os.scandir(folder) as entries:
            for entry in entries:
                if skip(entry.name) or _leads_to_folder(entry):
                    continue
                (folders if _is_folder(entry) else files).append(entry.name)
    except OSError as error:
        lost(folder, error)
    folders.sort()
    yield folder, folders, sorted(files)
    for name in folders:
        yield from walk(folder / name, lost, skip)


def _is_folder(entry: os.DirEntry) -> bool:
    try:
        return entry.is_dir(follow_symlinks=False)
    except OSError:
        return False  # whoever asks for its size next hears why


def _leads_to_folder(entry: os.DirEntry) -> bool:
    try:
        return entry.is_symlink() and entry.is_dir()
    except OSError:
        return False


def reason(path: Path, error: OSError) -> str:
    """Why something could not be read, for a person."""
    if error.errno == errno.EIO:
        return "the card or drive has an error there"
    if error.errno == errno.ENOENT and path.name.endswith("."):
        return "its name ends with a dot, and Linux can't open a name like that on this card"
    return error.strerror or str(error)


def _ask(*command: str) -> str:
    """What a program of the system says. Nothing, if it isn't there or doesn't know."""
    try:
        return subprocess.run(command, capture_output=True, text=True, errors="replace", timeout=20, check=False).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def _mounted(path: Path) -> tuple[str, str]:
    """The drive that a path lies on, and where it is mounted: ("/dev/sdb1", "/run/media/you/EOS_DIGITAL")."""
    try:
        found = json.loads(_ask("findmnt", "-Jvo", "SOURCE,TARGET", "-T", str(path)))["filesystems"][0]
    except (ValueError, KeyError, IndexError):
        return "", ""
    return found.get("source") or "", found.get("target") or ""


def is_error(note: str, names: set[str]) -> bool:
    """Whether the system notes an error of one of these drives here.

    A real one looks like "critical medium error, dev sdb, sector 3211 op 0x0:(READ)" or
    "FAT-fs (sdb1): Directory bread(block 3211) failed". In brackets, as in "[sdb] Asking for
    cache data failed", it only says what a drive that was plugged in can't do. And not
    every drive can give room back (DISCARD).
    """
    if not re.search("error|failed", note, re.IGNORECASE) or re.search("DISCARD|ZEROES", note):
        return False
    return not names.isdisjoint(re.findall(r"[\w-]+", re.sub(r"\[[^\]]*\]", "", note)))


class Notes:
    """What the system has noted about the drive that a folder is on.

    Make it before anything is read: a card that was pulled out can't be asked for its
    name any more.
    """

    def __init__(self, folder: Path) -> None:
        self._folder = folder
        self._mount = source, target = _mounted(folder)
        self._names: set[str] = set()
        if not source.startswith("/dev/"):
            return  # on the network, or a camera on its cable
        self._names = set(_ask("lsblk", "-nslo", "KNAME", source).split())
        # Somebody may have looked at the card before, and what the computer still knows isn't read
        # again. So it is about everything since it was plugged in. The computer's own disk never
        # is, so there it is about this run only.
        self._since = f"@{_STARTED}"
        if source != _mounted(Path.home())[0]:
            self._since = _ask("systemctl", "show", "--timestamp=unix", "--property=ActiveEnterTimestamp",
                               "--value", target).strip() or self._since

    def has_errors(self) -> bool:
        """Whether that drive has had errors.

        Only somebody who may change the system can read its notes. For others this says no.
        And no for a card that isn't there any more: pulling it out makes errors as well.
        """
        if not self._names or _mounted(self._folder) != self._mount:
            return False
        notes = _ask("journalctl", "-kq", "-o", "cat", f"--since={self._since}")
        return any(is_error(note, self._names) for note in notes.splitlines())
