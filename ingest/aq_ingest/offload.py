"""Offload — copy a camera card onto the computer, check every byte, sort it by day.

PLAIN ENGLISH
-------------
You plug in the card from the Nikon, the RED, a phone or a drone. This copies
everything on it into

    ~/Videos/Offload/<the day it was filmed>/<the card's name>/

keeping the camera's own folders underneath, and then READS EVERY COPY BACK and
compares it with the card. Only a copy that matches the card byte for byte is
given its real name. That second read is what "verified" means, and it is the
whole reason to use this instead of dragging the card's folders across in Files:
a drag that went wrong halfway through can look exactly like one that worked.

Rules this module never breaks:

  * **The card is read, never written.** Nothing on it is created, renamed,
    changed or deleted. Not even its timestamps.
  * **Nothing on the computer is overwritten.** If a file of the same name is
    already there and it is the same file (same checksum), it is skipped —
    "already offloaded". If it is a DIFFERENT file with the same name (two cards
    that both have a DSC_0001.NEF), the new one gets a "-2" on the end instead.
  * **A copy is not trusted until it has been read back.** Until then it sits
    under a hidden ``.aq-offload-…partial`` name, so a copy that was interrupted
    (card pulled, computer asleep) can never be mistaken for a good one. Running
    the offload again simply starts that file again.
  * **Nothing is left out without a word.** A card that is dying may have folders or clips
    that can't be read any more. All the others are copied, and those are named at the
    end. On some cards a clip can even vanish from its folder without any program being
    told, so the system's own notes are looked at, too (see ``reading.py``).
  * **A RED clip is never split up.** A RED card holds reels (``*.RDM``
    folders) of clips (``*.RDC`` folders), and the several ``.R3D`` pieces of one
    clip only work together. So a whole ``.RDC`` folder is one unit: it goes to
    one day, under its own reel folder, with every piece inside.

Dates come from the files' own timestamps — the time the camera wrote them — so no
extra tools are needed and nothing has to be guessed. For a RED clip it is the
earliest timestamp inside the clip folder, so a clip that runs past midnight stays
with the day it started.

What ends up in each ``<day>/<card>/`` folder besides the footage:

  * ``offload-manifest.csv`` — one line per file: name, size, checksum, and what
    happened to it. Opens in any spreadsheet.
  * ``offload-checksums.xxh64`` (or ``.b2``) — the same checksums in the format
    the standard checking tools read, so years from now
    ``xxhsum -c offload-checksums.xxh64`` (or ``b2sum -c offload-checksums.b2``)
    proves the footage is still exactly what came off the card.

The checksum is xxHash64 — the one the film industry's ASC MHL standard uses —
when the ``xxhash`` Python library is present (the AquariusOS image ships it), and
BLAKE2b from Python's own library otherwise. Both catch a single wrong bit; the
first is just several times faster on a big card.

The command line lives at the bottom of this file:
    aq-ingest offload CARD [--to FOLDER] [--dry-run] [--then-editor-ready]
    aq-ingest offload auto on|off|status
"""

from __future__ import annotations

import argparse
import csv
import datetime as _dt
import hashlib
import json
import os
import shutil
import stat
import subprocess
import sys
import time
from dataclasses import dataclass, field
from pathlib import Path

from . import notify, reading
from .config import state_dir
from .progress import Snapshot, format_time_left

# --------------------------------------------------------------------------------------
# Names and constants
# --------------------------------------------------------------------------------------

#: Where offloads go unless --to says otherwise.
DEFAULT_DESTINATION = "~/Videos/Offload"

#: Written into every <day>/<card>/ folder.
MANIFEST_NAME = "offload-manifest.csv"
CHECKSUM_PREFIX = "offload-checksums"

#: A copy that has not been read back yet. Hidden, and obviously unfinished.
PARTIAL_PREFIX = ".aq-offload-"
PARTIAL_SUFFIX = ".partial"

#: How much to read at once. Big enough that a fast CFexpress card is not slowed
#: down by Python, small enough not to matter for memory.
CHUNK = 8 * 1024 * 1024

#: Things on a card that are not footage: litter from Macs and Windows, and the
#: EditorReady folder that "Make Editor-Ready" writes if it was run on the card
#: itself (those are copies we can always make again, and they are big).
JUNK_NAMES = {
    ".trashes",
    ".spotlight-v100",
    ".fseventsd",
    ".temporaryitems",
    ".ds_store",
    "lost+found",
    "system volume information",
    "$recycle.bin",
    "editorready",
}

#: Statuses, as printed and as written into the manifest.
COPIED = "copied"
RENAMED = "copied (renamed)"
ALREADY = "already offloaded"
FAILED = "failed"
WOULD_COPY = "would copy"
WOULD_CHECK = "would check"

#: The turn-it-off switch for the "Camera card detected" question. A file, so
#: that systemd can read it too (ConditionPathExists in the service).
AUTO_OFF_FLAG = "card-offload-auto.off"
AUTO_SERVICE = "aquarius-card-offload.service"


# --------------------------------------------------------------------------------------
# Is this a camera card?
# --------------------------------------------------------------------------------------


@dataclass(frozen=True)
class Card:
    """A folder that looks like the top of a camera card."""

    root: Path
    kind: str  # "red", "nikon", "dcim" or "private"
    camera: str  # a human word: "RED", "Nikon", "Camera"
    label: str  # the folder name to file it under

    def describe(self) -> str:
        return {
            "red": "a RED card",
            "nikon": "a Nikon card",
            "dcim": "a camera card",
            "private": "a camera card",
        }.get(self.kind, "a camera card")


def safe_name(text: str) -> str:
    """Make a card's name safe to use as a folder name."""
    cleaned = "".join(ch if (ch.isprintable() and ch not in "/\\") else "_" for ch in text)
    cleaned = cleaned.strip().strip(".")
    return cleaned


def detect_card(root: Path | str) -> Card | None:
    """Return a Card if ``root`` looks like the top of a camera card, else None.

    A camera card is recognised by what is at its very top — the folders every
    camera writes, by industry standard or by maker's habit:

        DCIM/      every stills camera, phone and drone (the "DCF" standard)
        NIKON*/    Nikon's own folder beside DCIM (the ZR writes one)
        PRIVATE/   Sony and Panasonic video (AVCHD, XAVC)
        *.RDM/     a RED reel

    Only the top level is looked at, so this is quick even on a full card and on a
    slow reader, and it never mistakes your home folder (which merely contains a
    phone backup somewhere deep inside) for a card.
    """
    root = Path(root)
    try:
        if not root.is_dir():
            return None
    except OSError:
        return None

    # Of a card that is dying, some names are enough to know that it is one.
    _, names, _ = next(reading.walk(root, lambda path, error: None))
    upper = [name.upper() for name in names]
    if any(name.endswith(".RDM") for name in upper):
        kind, camera = "red", "RED"
    elif any(name.startswith("NIKON") for name in upper):
        kind, camera = "nikon", "Nikon"
    elif "DCIM" in upper:
        kind, camera = "dcim", "Camera"
    elif "PRIVATE" in upper:
        kind, camera = "private", "Camera"
    else:
        return None

    label = safe_name(root.name) or camera
    return Card(root=root, kind=kind, camera=camera, label=label)


# --------------------------------------------------------------------------------------
# Planning: what is on the card, and where does each piece go?
# --------------------------------------------------------------------------------------


@dataclass
class Unit:
    """Something copied as one piece: a single file, or one whole RED clip folder."""

    files: list[Path]  # absolute paths on the card
    rel_files: list[Path]  # the same, relative to the card's top
    day: str  # YYYY-MM-DD
    size: int
    red_clip: Path | None = None  # the .RDC folder, relative to the card, for RED

    @property
    def name(self) -> str:
        return (self.red_clip or self.rel_files[0]).name


def _is_junk(name: str) -> bool:
    lowered = name.lower()
    return (
        lowered in JUNK_NAMES
        or name.startswith("._")
        or (name.startswith(PARTIAL_PREFIX) and name.endswith(PARTIAL_SUFFIX))
    )


def _day_of(mtime: float) -> str:
    return _dt.datetime.fromtimestamp(mtime).date().isoformat()


def plan_units(card_root: Path) -> tuple[list[Unit], list[FileResult]]:
    """Walk the card and group what is on it into units, each with its day.

    Sorted, so the same card always comes out in the same order. The second list is what
    the card has, but what can't be read: folders and files, as results that have failed.
    """
    card_root = Path(card_root)
    units: list[Unit] = []
    lost: list[FileResult] = []

    def lose(path: Path, error: OSError) -> None:
        lost.append(FileResult(path, None, FAILED, 0, None, reading.reason(path, error), of_card=True))

    for here, folders, files in reading.walk(card_root, lose, _is_junk):
        # A RED clip folder: take the whole thing, do not walk into it separately.
        red_clips = [d for d in folders if d.upper().endswith(".RDC")]
        folders[:] = [d for d in folders if d not in red_clips]
        for clip in red_clips:
            pieces = [
                (path, st)
                for folder, _, names in reading.walk(here / clip, lose, _is_junk)
                for path, st in _regular(folder, names, lose)
            ]
            if pieces:
                units.append(_unit(card_root, pieces, (here / clip).relative_to(card_root)))
        units.extend(_unit(card_root, [piece]) for piece in _regular(here, files, lose))

    return sorted(units, key=lambda u: (u.day, str(u.red_clip or u.rel_files[0]))), lost


def _regular(folder: Path, names: list[str], lose: reading.Lost) -> list[tuple[Path, os.stat_result]]:
    """The real files among these names, each with its size and time."""
    out = []
    for path in (folder / name for name in names):
        try:
            st = path.lstat()
        except OSError as error:
            lose(path, error)
            continue
        if stat.S_ISREG(st.st_mode):
            out.append((path, st))
    return out


def _unit(card_root: Path, pieces: list[tuple[Path, os.stat_result]], red_clip: Path | None = None) -> Unit:
    return Unit(
        files=[path for path, _ in pieces],
        rel_files=[path.relative_to(card_root) for path, _ in pieces],
        day=_day_of(min(st.st_mtime for _, st in pieces)),
        size=sum(st.st_size for _, st in pieces),
        red_clip=red_clip,
    )


@dataclass
class CardSummary:
    files: int
    size: int
    days: list[str]
    lost: int = 0  # folders and files that can't be read


def summarize_card(card_root: Path) -> CardSummary:
    units, lost = plan_units(card_root)
    return CardSummary(
        files=sum(len(u.files) for u in units),
        size=sum(u.size for u in units),
        days=sorted({u.day for u in units}),
        lost=len(lost),
    )


def human_size(size: int) -> str:
    value = float(size)
    for unit in ("bytes", "KB", "MB", "GB", "TB"):
        if value < 1000 or unit == "TB":
            if unit == "bytes":
                return f"{int(value)} bytes"
            return f"{value:.1f} {unit}"
        value /= 1000
    return f"{size} bytes"  # pragma: no cover


# --------------------------------------------------------------------------------------
# Checksums
# --------------------------------------------------------------------------------------


def best_algorithm() -> str:
    """xxh64 if the xxhash library is here, otherwise blake2b (always here)."""
    try:
        import xxhash  # noqa: F401
    except ImportError:
        return "blake2b"
    return "xxh64"


def new_hasher(algorithm: str):
    if algorithm == "xxh64":
        import xxhash

        return xxhash.xxh64()
    if algorithm == "blake2b":
        return hashlib.blake2b()
    raise ValueError(f"unknown checksum type {algorithm!r}")


#: The file extension each checking tool expects.
CHECKSUM_EXTENSION = {"xxh64": "xxh64", "blake2b": "b2"}
#: And the command that checks it, for the documentation and the manifest header.
CHECKSUM_TOOL = {"xxh64": "xxhsum -c", "blake2b": "b2sum -c"}


def hash_file(path: Path, algorithm: str, *, drop_cache: bool = False) -> str:
    """Read a whole file and return its checksum.

    ``drop_cache`` asks the kernel to forget what it has cached of this file
    first, so the read really comes from the disk. Without it, "reading back"
    a file you have just written would mostly read back the computer's own
    memory, and prove much less than it sounds like.
    """
    hasher = new_hasher(algorithm)
    with open(path, "rb") as handle:
        if drop_cache:
            _forget_cache(handle.fileno())
        while True:
            chunk = handle.read(CHUNK)
            if not chunk:
                break
            hasher.update(chunk)
    return hasher.hexdigest()


def _forget_cache(fd: int) -> None:
    try:
        os.posix_fadvise(fd, 0, 0, os.POSIX_FADV_DONTNEED)
    except (AttributeError, OSError):
        pass


# --------------------------------------------------------------------------------------
# Copying one file, safely
# --------------------------------------------------------------------------------------


class VerifyError(Exception):
    """The copy, read back, did not match the card."""


class CardError(Exception):
    """The card can't be read there. That is something else than a disk that is full or broken."""


def partial_path(final: Path) -> Path:
    return final.with_name(f"{PARTIAL_PREFIX}{final.name}{PARTIAL_SUFFIX}")


def _write_and_hash(src: Path, tmp: Path, algorithm: str, on_bytes=None) -> str:
    """Copy src to tmp, hashing the bytes as they go past. Returns the card's checksum.

    The card is opened read-only. Its timestamps are copied onto the new file so
    the copy says when it was FILMED, not when it was copied.
    """
    hasher = new_hasher(algorithm)
    st = _of_card(src, os.stat, src)
    with _of_card(src, open, src, "rb") as source, open(tmp, "wb") as dest:
        while True:
            chunk = _next_piece(src, source)
            if not chunk:
                break
            hasher.update(chunk)
            dest.write(chunk)
            if on_bytes is not None:
                on_bytes(len(chunk))
        dest.flush()
        os.utime(dest.fileno(), ns=(st.st_atime_ns, st.st_mtime_ns))
        os.fsync(dest.fileno())
    return hasher.hexdigest()


def _of_card(src: Path, ask, *args):
    try:
        return ask(*args)
    except OSError as error:
        raise CardError(reading.reason(src, error)) from error


def _next_piece(src: Path, source) -> bytes:
    """The next CHUNK of a file on the card. Where that fails, it is tried once more."""
    at = source.tell()
    for _attempt in range(ATTEMPTS - 1):
        try:
            return source.read(CHUNK)
        except OSError:
            source.seek(at)
    return _of_card(src, source.read, CHUNK)


def _fsync_dir(folder: Path) -> None:
    try:
        fd = os.open(folder, os.O_RDONLY | os.O_DIRECTORY)
    except OSError:
        return
    try:
        os.fsync(fd)
    except OSError:
        pass
    finally:
        os.close(fd)


#: How many times to try a file before calling it failed. Two: one fault can be a
#: hiccup of a USB reader; the same fault twice is something real.
ATTEMPTS = 2


def copy_verified(src: Path, final: Path, algorithm: str, on_bytes=None) -> str:
    """Copy one file, read it back, and only then give it its real name.

    Returns the checksum. Raises VerifyError if the copy never matched, CardError if
    the card can't be read there, and FileExistsError if something appeared at
    ``final`` in the meantime (it is never overwritten). Leaves nothing behind on failure.
    """
    size = _of_card(src, os.stat, src).st_size
    final.parent.mkdir(parents=True, exist_ok=True)
    tmp = partial_path(final)
    problem = ""
    for _attempt in range(ATTEMPTS):
        try:
            source_hash = _write_and_hash(src, tmp, algorithm, on_bytes)
            copy_size = os.stat(tmp).st_size
            copy_hash = hash_file(tmp, algorithm, drop_cache=True)
        except BaseException:
            _remove_quietly(tmp)
            raise
        if copy_size == size and copy_hash == source_hash:
            if final.exists():
                _remove_quietly(tmp)
                raise FileExistsError(f"{final} appeared while it was being copied")
            os.rename(tmp, final)
            _fsync_dir(final.parent)
            return source_hash
        problem = (
            f"the copy read back as {copy_size} bytes, checksum {copy_hash}; "
            f"the card has {size} bytes, checksum {source_hash}"
        )
        _remove_quietly(tmp)
    raise VerifyError(
        f"{src.name}: the copy did not match the card, twice. {problem}. "
        "Nothing was kept, and the card is untouched — try a different card reader "
        "or cable, or check the destination drive."
    )


def _remove_quietly(path: Path) -> None:
    try:
        path.unlink()
    except FileNotFoundError:
        pass
    except OSError:
        pass


def suffixed(path: Path, number: int) -> Path:
    """DSC_0001.NEF -> DSC_0001-2.NEF ; A001_1218AB.RDM -> A001_1218AB-2.RDM"""
    return path.with_name(f"{path.stem}-{number}{path.suffix}")


# --------------------------------------------------------------------------------------
# The whole offload
# --------------------------------------------------------------------------------------


@dataclass
class FileResult:
    source: Path
    dest: Path | None
    status: str
    size: int
    checksum: str | None = None
    message: str = ""
    of_card: bool = False  # it failed because the card can't be read there

    def as_dict(self) -> dict:
        return {
            "source": str(self.source),
            "dest": str(self.dest) if self.dest else None,
            "status": self.status,
            "size": self.size,
            "checksum": self.checksum,
            "message": self.message,
        }


@dataclass
class Report:
    card: Card
    destination: Path
    algorithm: str
    dry_run: bool
    results: list[FileResult] = field(default_factory=list)
    folders: list[Path] = field(default_factory=list)  # every <day>/<card> folder used
    stopped: str = ""  # set when the whole run could not go ahead
    #: The system has noted errors of this card, so files may be missing that nobody knows of.
    card_errors: bool = False

    def count(self, *statuses: str) -> int:
        return sum(1 for r in self.results if r.status in statuses)

    def bytes_of(self, *statuses: str) -> int:
        return sum(r.size for r in self.results if r.status in statuses)

    @property
    def failures(self) -> list[FileResult]:
        return [r for r in self.results if r.status == FAILED]

    @property
    def ok(self) -> bool:
        return not self.stopped and not self.failures and not self.card_errors

    @property
    def advice(self) -> str:
        """What to do when something went wrong."""
        text = "The card is untouched. Do not format it. "
        if self.card_errors or any(r.of_card for r in self.failures):
            return text + (
                "Plug it in again, best with another card reader or cable, and run the offload "
                "once more: what is here already is skipped."
            )
        return text + "Run the offload again."

    def summary(self) -> str:
        if self.stopped:
            return self.stopped
        if self.dry_run:
            new = self.count(WOULD_COPY)
            check = self.count(WOULD_CHECK)
            text = (
                f"Dry run — nothing was copied. Would copy {_files(new)} "
                f"({human_size(self.bytes_of(WOULD_COPY))})"
            )
            if check:
                text += f"; {_files(check)} already have a same-named copy and would be checked"
            if self.failures:
                text += f"; {len(self.failures)} can't be read"
            return text + "."
        copied = self.count(COPIED, RENAMED)
        parts = [f"Copied and verified {_files(copied)} ({human_size(self.bytes_of(COPIED, RENAMED))})"]
        renamed = self.count(RENAMED)
        if renamed:
            parts.append(f"{renamed} renamed because a different file had the same name")
        already = self.count(ALREADY)
        if already:
            parts.append(f"{already} already offloaded")
        parts.append(f"{len(self.failures)} failed")
        return ", ".join(parts) + (f". {CARD_ERRORS}" if self.card_errors else ".")


CARD_ERRORS = "The card had errors, so clips may be missing without anybody knowing which."


def _files(count: int) -> str:
    return f"{count} file" if count == 1 else f"{count} files"


class ByteProgress:
    """Progress measured in bytes copied, which is what a card offload really is."""

    def __init__(self, total_bytes: int, total_files: int, *, clock=time.monotonic) -> None:
        self.total_bytes = max(1, total_bytes)
        self.total_files = total_files
        self.done_bytes = 0
        self.files_done = 0
        self.name = ""
        self._clock = clock
        self._started = clock()
        self._eta: float | None = None

    def add(self, count: int) -> None:
        self.done_bytes += count

    def snapshot(self) -> Snapshot:
        fraction = min(1.0, self.done_bytes / self.total_bytes)
        elapsed = self._clock() - self._started
        seconds = None
        if elapsed >= 2.0 and fraction >= 0.01:
            raw = elapsed * (1.0 - fraction) / fraction
            self._eta = raw if self._eta is None else 0.3 * raw + 0.7 * self._eta
            seconds = self._eta
        return Snapshot(
            percent=int(fraction * 100),
            files_done=self.files_done,
            total=self.total_files,
            name=self.name,
            time_left=format_time_left(seconds),
        )


def destination_root(to: Path | str | None) -> Path:
    return Path(os.path.expanduser(str(to or DEFAULT_DESTINATION)))


def offload(
    card: Card,
    destination: Path,
    *,
    dry_run: bool = False,
    algorithm: str | None = None,
    on_progress=None,
) -> Report:
    """Copy the card into ``destination``. The one function everything else calls."""
    algorithm = algorithm or best_algorithm()
    report = Report(card=card, destination=destination, algorithm=algorithm, dry_run=dry_run)
    notes = reading.Notes(card.root)
    units, report.results = plan_units(card.root)
    if not units:
        # An empty card and one that can't be read look the same at first.
        report.card_errors = notes.has_errors()
        if report.ok:
            report.stopped = f"There is nothing to copy on {card.label}."
        return report

    for unit in units:
        folder = destination / unit.day / card.label
        if folder not in report.folders:
            report.folders.append(folder)

    if dry_run:
        for unit in units:
            base = destination / unit.day / card.label
            for src, rel in zip(unit.files, unit.rel_files):
                target = base / rel
                status = WOULD_CHECK if target.exists() else WOULD_COPY
                report.results.append(FileResult(src, target, status, _size(src)))
        return report

    # Room check, before a single byte moves. Counting only what is not already
    # there, so a second run of a half-finished offload is not refused.
    needed = sum(
        _size(src)
        for unit in units
        for src, rel in zip(unit.files, unit.rel_files)
        if not (destination / unit.day / card.label / rel).exists()
    )
    free = _free_space(destination)
    if free is not None and needed > free:
        report.stopped = (
            f"Not enough room: {card.label} needs {human_size(needed)} and "
            f"{_nearest_existing(destination)} has {human_size(free)} free. Nothing was copied."
        )
        return report

    total_files = sum(len(u.files) for u in units)
    progress = ByteProgress(sum(u.size for u in units), total_files)

    def tick(count: int) -> None:
        progress.add(count)
        if on_progress is not None:
            on_progress(progress.snapshot())

    for unit in units:
        progress.name = unit.name
        if on_progress is not None:
            on_progress(progress.snapshot())
        if unit.red_clip is not None:
            report.results.extend(_offload_red(unit, destination, card, algorithm, tick))
        else:
            report.results.append(_offload_file(unit, destination, card, algorithm, tick))
        progress.files_done += len(unit.files)

    for folder in report.folders:
        rows = [r for r in report.results if r.dest is not None and _is_under(r.dest, folder)]
        if rows:
            write_manifest(folder, rows, algorithm)
    report.card_errors = notes.has_errors()
    return report


def _size(path: Path) -> int:
    try:
        return path.stat().st_size
    except OSError:
        return 0


def _nearest_existing(path: Path) -> Path:
    path = Path(path)
    while not path.exists() and path != path.parent:
        path = path.parent
    return path


def _free_space(path: Path) -> int | None:
    try:
        return shutil.disk_usage(_nearest_existing(path)).free
    except OSError:
        return None


def _is_under(path: Path, folder: Path) -> bool:
    try:
        path.relative_to(folder)
    except ValueError:
        return False
    return True


def _same_file(src: Path, target: Path, algorithm: str) -> tuple[bool, str | None]:
    """Is ``target`` already an exact copy of ``src``? Returns (same, its checksum)."""
    try:
        there, here = target.stat(), src.stat()
        if there.st_size != here.st_size:
            return False, None
        try:
            src_hash = hash_file(src, algorithm)
        except OSError:
            # The card can't be read there any more. A copy only ever gets its real name after it was
            # checked, and keeps the camera's time (some drives only know it to two seconds). So with
            # the same size and time, this is the one from an earlier run, and all that is left of it.
            same = abs(there.st_mtime - here.st_mtime) <= 2
            return same, hash_file(target, algorithm) if same else None
        return hash_file(target, algorithm) == src_hash, src_hash
    except OSError:
        return False, None


def _failed(src: Path, target: Path, size: int, error: Exception) -> FileResult:
    return FileResult(src, target, FAILED, size, None, str(error), of_card=isinstance(error, CardError))


def _offload_file(unit: Unit, destination: Path, card: Card, algorithm: str, tick) -> FileResult:
    src, rel = unit.files[0], unit.rel_files[0]
    final = destination / unit.day / card.label / rel
    size = unit.size
    candidate, number = final, 2
    try:
        while candidate.exists():
            same, checksum = _same_file(src, candidate, algorithm)
            if same:
                tick(size)
                return FileResult(src, candidate, ALREADY, size, checksum)
            candidate = suffixed(final, number)
            number += 1
        checksum = copy_verified(src, candidate, algorithm, tick)
    except (VerifyError, CardError, OSError) as exc:
        return _failed(src, candidate, size, exc)
    status = COPIED if candidate == final else RENAMED
    return FileResult(src, candidate, status, size, checksum)


def _offload_red(unit: Unit, destination: Path, card: Card, algorithm: str, tick) -> list[FileResult]:
    """One RED clip, all or nothing as to WHERE it goes.

    Every piece of the clip lands in the same .RDC folder. If that folder already
    exists on the computer and holds something DIFFERENT under one of the same
    names, the whole clip goes into a renamed REEL folder (A001_1218AB-2.RDM) so
    the clip folder and every file in it keep the names RED's software expects.
    Pieces already there and identical are skipped, which is also how an
    interrupted offload carries on where it stopped.
    """
    base = destination / unit.day / card.label
    top = unit.rel_files[0].parts[0]
    number = 1
    while True:
        top_name = top if number == 1 else suffixed(Path(top), number).name
        targets = [base / top_name / Path(*rel.parts[1:]) if len(rel.parts) > 1 else base / top_name
                   for rel in unit.rel_files]
        plan: list[tuple[Path, Path, str | None]] = []  # (src, target, checksum if already there)
        conflict = False
        for src, target in zip(unit.files, targets):
            if target.exists():
                same, checksum = _same_file(src, target, algorithm)
                if not same:
                    conflict = True
                    break
                plan.append((src, target, checksum))
            else:
                plan.append((src, target, None))
        if not conflict:
            break
        number += 1

    status_new = COPIED if number == 1 else RENAMED
    results: list[FileResult] = []
    for src, target, checksum in plan:
        size = _size(src)
        if checksum is not None:
            tick(size)
            results.append(FileResult(src, target, ALREADY, size, checksum))
            continue
        try:
            checksum = copy_verified(src, target, algorithm, tick)
        except (VerifyError, CardError, OSError) as exc:
            results.append(_failed(src, target, size, exc))
            continue
        results.append(FileResult(src, target, status_new, size, checksum))
    return results


# --------------------------------------------------------------------------------------
# The manifest
# --------------------------------------------------------------------------------------

MANIFEST_FIELDS = ["file", "size_bytes", "checksum_type", "checksum", "result", "card_path", "offloaded_at"]


def write_manifest(folder: Path, rows: list[FileResult], algorithm: str) -> None:
    """Add this run's files to the folder's manifest and checksum list.

    A second offload into the same folder (the next card of the same day, or a
    re-run) MERGES with what is there rather than replacing it, so the manifest
    always describes everything in the folder. Each file is written beside the
    old one and then swapped in, so a crash mid-write cannot leave a half
    manifest.
    """
    manifest = folder / MANIFEST_NAME
    existing: dict[str, dict] = {}
    if manifest.exists():
        try:
            with manifest.open(newline="", encoding="utf-8") as handle:
                for row in csv.DictReader(handle):
                    if row.get("file"):
                        existing[row["file"]] = row
        except (OSError, csv.Error):
            existing = {}

    stamp = _dt.datetime.now().astimezone().isoformat(timespec="seconds")
    for result in rows:
        if result.dest is None:
            continue
        rel = result.dest.relative_to(folder).as_posix()
        if result.status == FAILED and rel in existing:
            continue  # never let a failed retry hide a good earlier copy
        existing[rel] = {
            "file": rel,
            "size_bytes": str(result.size),
            "checksum_type": algorithm if result.checksum else "",
            "checksum": result.checksum or "",
            "result": result.status,
            "card_path": str(result.source),
            "offloaded_at": stamp,
        }

    ordered = [existing[key] for key in sorted(existing)]
    _write_atomic(manifest, _render_csv(ordered))

    by_algorithm: dict[str, list[dict]] = {}
    for row in ordered:
        if row.get("checksum") and row.get("result") != FAILED:
            by_algorithm.setdefault(row["checksum_type"], []).append(row)
    for algo, algo_rows in by_algorithm.items():
        ext = CHECKSUM_EXTENSION.get(algo, algo)
        lines = [f"{row['checksum']}  {row['file']}" for row in algo_rows]
        _write_atomic(folder / f"{CHECKSUM_PREFIX}.{ext}", "\n".join(lines) + "\n")


def _render_csv(rows: list[dict]) -> str:
    import io

    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, fieldnames=MANIFEST_FIELDS, extrasaction="ignore")
    writer.writeheader()
    writer.writerows(rows)
    return buffer.getvalue()


def _write_atomic(path: Path, text: str) -> None:
    tmp = path.with_name(f".{path.name}.tmp")
    with tmp.open("w", encoding="utf-8", newline="") as handle:
        handle.write(text)
        handle.flush()
        os.fsync(handle.fileno())
    os.replace(tmp, path)
    _fsync_dir(path.parent)


def read_manifest(folder: Path) -> list[dict]:
    with (folder / MANIFEST_NAME).open(newline="", encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


# --------------------------------------------------------------------------------------
# Notifications
# --------------------------------------------------------------------------------------


def _home_short(path: Path) -> str:
    home = str(Path.home())
    text = str(path)
    if text == home or text.startswith(home + os.sep):
        return "~" + text[len(home):]
    return text


class OffloadNotifier(notify.Notifier):
    """The same one-notification-redrawn-in-place as Make Editor-Ready, with offload words."""

    sync_tag = "aq-ingest-offload"

    def offload_start(self, card: Card, files: int, size: int, destination: Path) -> None:
        if not self.active:
            return
        if self.dry_run:
            title, body = f"Checking {card.label}", "Seeing what an offload would copy. Nothing will be copied."
        else:
            title = f"Offloading {card.label}"
            body = (
                f"Copying {_files(files)} ({human_size(size)}) to {notify.escape(_home_short(destination))}. "
                "Every file is read back and checked. The card is not changed."
            )
        argv = self._base_argv(
            title,
            body,
            urgency="low",
            expire=None if self.dry_run else notify.NEVER_EXPIRE,
            progress=None if self.dry_run else 0,
            extra=["--print-id"],
        )
        self._title = title
        self._notification_id = self._read_id(self._dispatch(argv, timeout=15))
        self._last_progress = self._clock()
        self._last_percent = 0

    def offload_working(self, snapshot: Snapshot) -> None:
        if not self.active or self.dry_run:
            return
        if snapshot.percent == self._last_percent:
            return
        now = self._clock()
        if now - self._last_progress < notify.PROGRESS_INTERVAL:
            return
        self._last_progress = now
        self._last_percent = snapshot.percent
        parts = [f"Copying {notify.escape(notify.shorten(snapshot.name or 'files'))}"]
        if snapshot.total > 1:
            parts.append(f"{snapshot.file_number} of {snapshot.total}")
        parts.append(f"{snapshot.percent}%")
        if snapshot.time_left:
            parts.append(snapshot.time_left)
        argv = self._base_argv(
            getattr(self, "_title", "Offloading your card"),
            " · ".join(parts),
            urgency="low",
            expire=notify.NEVER_EXPIRE,
            progress=snapshot.percent,
        )
        self._dispatch(argv, timeout=15)

    def offload_finish(self, report: Report, *, offer_open: bool = True) -> None:
        if not self.active:
            return
        title, body, urgency = finish_message(report)
        folder = open_folder_for(report)
        if offer_open and folder is not None and not report.dry_run and self.supports_actions():
            argv = self._base_argv(
                title, body, urgency=urgency,
                extra=[f"--action={notify.OPEN_ACTION}={notify.OPEN_ACTION_LABEL}"],
            )
            proc = self._dispatch(argv, timeout=3600)
            if proc is not None and notify.OPEN_ACTION in (proc.stdout or "").split():
                try:
                    self._opener(folder)
                except Exception:  # noqa: BLE001 — a nicety
                    pass
            return
        self._dispatch(self._base_argv(title, body, urgency=urgency), timeout=15)

    def offload_failure(self, message: str) -> None:
        if not self.active:
            return
        self._dispatch(
            self._base_argv("Offload could not run", notify.escape(message.strip()), urgency="critical"),
            timeout=15,
        )


def finish_message(report: Report) -> tuple[str, str, str]:
    """(title, body, urgency) for the last notification. Pure, so it is testable."""
    label = report.card.label
    lines = [notify.escape(report.summary())]
    if report.stopped:
        return f"{label} was not offloaded", lines[0], "critical"
    if report.dry_run:
        return "Preview only — nothing was copied", "\n".join(lines), "normal"
    failures = report.failures
    if failures:
        named = ", ".join(notify.escape(notify.shorten(r.source.name)) for r in failures[:4])
        if len(failures) > 4:
            named += f", and {len(failures) - 4} more"
        lines.append(f"Could not copy: {named}")
    if not report.ok:
        lines.append(report.advice)
        title = f"{label} may be breaking" if report.card_errors else f"{_things(failures)} could not be offloaded"
        return title, "\n".join(lines), "critical"
    folder = open_folder_for(report)
    if folder is not None:
        lines.append(f"Copied to: {notify.escape(_home_short(folder))}")
    lines.append("Every file was read back and matches the card. You can eject it now.")
    return f"{label} is offloaded and verified", "\n".join(lines), "normal"


def _things(failures: list[FileResult]) -> str:
    """How many files, or no number if it isn't known: a folder that can't be read has some, too."""
    return _files(len(failures)) if all(r.dest is not None for r in failures) else "Something on the card"


def open_folder_for(report: Report) -> Path | None:
    """The one folder worth opening: the day folder if there is one day, else the top."""
    if not report.folders:
        return None
    if len(report.folders) == 1:
        return report.folders[0]
    return report.destination


# --------------------------------------------------------------------------------------
# The record in ~/.local/state/aquarius/ingest.log
# --------------------------------------------------------------------------------------


def write_log(report: Report, path: Path | None = None) -> Path | None:
    target = Path(path) if path else state_dir() / "ingest.log"
    stamp = _dt.datetime.now().astimezone().strftime("%Y-%m-%d %H:%M:%S %z")
    lines = [f"[{stamp}] offload {report.card.root} -> {report.destination}: {report.summary()}"]
    for result in report.results:
        arrow = f" -> {result.dest}" if result.dest else ""
        lines.append(f"    {result.status:<20} {result.source}{arrow}")
        if result.message:
            lines.append(f"        {result.message}")
    try:
        target.parent.mkdir(parents=True, exist_ok=True)
        with target.open("a", encoding="utf-8") as handle:
            handle.write("\n".join(lines) + "\n")
    except OSError:
        return None
    return target


# --------------------------------------------------------------------------------------
# "Camera card detected — Offload?" on/off
# --------------------------------------------------------------------------------------


def auto_flag_path() -> Path:
    base = os.environ.get("XDG_CONFIG_HOME") or os.path.join(Path.home(), ".config")
    return Path(base) / "aquarius" / AUTO_OFF_FLAG


def auto_is_on() -> bool:
    return not auto_flag_path().exists()


def _systemctl(*args: str) -> subprocess.CompletedProcess:
    try:
        return subprocess.run(
            ["systemctl", "--user", *args],
            capture_output=True, text=True, check=False, timeout=15,
        )
    except (OSError, subprocess.SubprocessError):
        return subprocess.CompletedProcess(args=args, returncode=1, stdout="", stderr="")


def auto_command(action: str) -> int:
    flag = auto_flag_path()
    if action == "on":
        _remove_quietly(flag)
        _systemctl("reset-failed", AUTO_SERVICE)
        _systemctl("start", AUTO_SERVICE)
        print("On. When you plug in a camera card you will be asked whether to offload it.")
        print("Nothing is ever copied until you click Offload.")
        return 0
    if action == "off":
        flag.parent.mkdir(parents=True, exist_ok=True)
        flag.write_text(
            "This file switches off the 'Camera card detected — Offload?' question.\n"
            "Delete it, or run 'aq ingest offload auto on', to have the question back.\n",
            encoding="utf-8",
        )
        _systemctl("stop", AUTO_SERVICE)
        print("Off. Plugging in a card will no longer ask anything.")
        print("You can still offload a card by right-clicking it in Files, or with 'aq ingest offload'.")
        return 0
    if action == "status":
        running = _systemctl("is-active", AUTO_SERVICE).stdout.strip() or "unknown"
        if auto_is_on():
            print("On — plugging in a camera card asks whether to offload it.")
        else:
            print(f"Off — switched off by {flag}")
        print(f"The watcher ({AUTO_SERVICE}) is: {running}")
        return 0
    print(f"aq-ingest offload auto: '{action}' is not on, off or status.", file=sys.stderr)
    return 2


# --------------------------------------------------------------------------------------
# The command line
# --------------------------------------------------------------------------------------

DESCRIPTION = """\
Copy a camera card onto this computer, check every file, and sort it by day.

Everything goes into ~/Videos/Offload/<day filmed>/<card name>/, keeping the
camera's own folders. Each copy is read back and compared with the card before
it is given its real name. The card itself is never changed.
"""

EPILOG = """\
examples:
  aq-ingest offload /run/media/$USER/NIKON_ZR
  aq-ingest offload --dry-run /run/media/$USER/RED_A001
  aq-ingest offload --to /run/media/$USER/Shuttle /run/media/$USER/NIKON_ZR
  aq-ingest offload --then-editor-ready /run/media/$USER/PHONE
  aq-ingest offload auto off        stop asking when a card is plugged in

Beginner's guide: docs/restart/card-offload.md
"""


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="aq-ingest offload",
        description=DESCRIPTION,
        epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("card", type=Path, help="the card (the folder it is mounted on)")
    parser.add_argument("--to", type=Path, default=None,
                        help=f"where to put it (default: {DEFAULT_DESTINATION})")
    parser.add_argument("--dry-run", action="store_true", help="say what would be copied, copy nothing")
    parser.add_argument("--then-editor-ready", action="store_true",
                        help="when the offload is done, run Make Editor-Ready on the copies")
    parser.add_argument("--notify", action="store_true",
                        help="report progress and the result as desktop notifications")
    parser.add_argument("--json", action="store_true", help="print the report as JSON")
    parser.add_argument("--any-folder", action="store_true",
                        help="offload a folder even if it does not look like a camera card")
    return parser


def main(argv: list[str] | None = None) -> int:
    argv = list(sys.argv[1:] if argv is None else argv)
    if argv and argv[0] == "auto":
        if len(argv) != 2:
            print("usage: aq-ingest offload auto on|off|status", file=sys.stderr)
            return 2
        return auto_command(argv[1])

    args = build_parser().parse_args(argv)
    notifier = OffloadNotifier(enabled=args.notify, dry_run=args.dry_run)

    root = Path(os.path.expanduser(str(args.card)))
    card = detect_card(root)
    if card is None:
        if args.any_folder and root.is_dir():
            card = Card(root=root, kind="folder", camera="Folder", label=safe_name(root.name) or "Folder")
        else:
            message = (
                f"{root} does not look like a camera card (no DCIM, NIKON, PRIVATE or .RDM folder "
                "at its top). Point at the card itself, or add --any-folder."
            )
            wrong: list[str] = []
            next(reading.walk(root, lambda path, error: wrong.append(reading.reason(path, error))))
            if wrong and root.is_dir():
                message = f"{root} could not be read: {wrong[0]}. Do not format it."
            print(message, file=sys.stderr)
            notifier.offload_failure(message)
            return 2

    destination = destination_root(args.to)
    try:
        if destination.resolve().is_relative_to(card.root.resolve()):
            message = "The destination is ON the card. Offload never writes to the card — choose another folder."
            print(message, file=sys.stderr)
            notifier.offload_failure(message)
            return 2
    except OSError:
        pass

    summary = summarize_card(card.root)
    notifier.offload_start(card, summary.files, summary.size, destination)
    terminal = _TerminalLine(enabled=False if args.json else None)

    def on_progress(snapshot: Snapshot) -> None:
        notifier.offload_working(snapshot)
        terminal.update(snapshot)

    try:
        report = offload(card, destination, dry_run=args.dry_run, on_progress=on_progress)
    finally:
        terminal.done()

    log_file = None if args.dry_run else write_log(report)

    if args.json:
        print(json.dumps({
            "card": str(card.root),
            "destination": str(destination),
            "checksum_type": report.algorithm,
            "dry_run": args.dry_run,
            "summary": report.summary(),
            "card_errors": report.card_errors,
            "folders": [str(f) for f in report.folders],
            "results": [r.as_dict() for r in report.results],
        }, indent=2))
    else:
        _print_human(report, log_file)

    chain = args.then_editor_ready and not args.dry_run and not report.stopped
    notifier.offload_finish(report, offer_open=not chain)

    code = 0 if report.ok else (2 if report.stopped else 1)
    if chain:
        folders = [str(f) for f in report.folders if f.is_dir()]
        if folders:
            from . import cli

            editor_args = (["--notify"] if args.notify else []) + folders
            print("\nNow making the copies editor-ready…")
            editor_code = cli.main(editor_args)
            code = code or editor_code
    return code


def _print_human(report: Report, log_file: Path | None) -> None:
    for result in report.results:
        if result.status in (ALREADY,) and not result.message:
            continue
        line = f"  {result.status:<18} {result.source.relative_to(report.card.root)}"
        if result.status == RENAMED and result.dest:
            line += f"  ->  {result.dest.name}"
        print(line)
        if result.message:
            print(f"      {result.message}")
    print()
    print(report.summary())
    if not report.dry_run and not report.stopped:
        for folder in report.folders:
            print(f"  {folder}")
        tool = CHECKSUM_TOOL.get(report.algorithm, "")
        print(f"Checksums ({report.algorithm}) are in each folder's {MANIFEST_NAME}"
              + (f"; '{tool} {CHECKSUM_PREFIX}.{CHECKSUM_EXTENSION[report.algorithm]}' re-checks them."
                 if tool else "."))
    if not report.ok and not report.stopped:
        print(f"\n{report.advice}", file=sys.stderr)
    elif not report.dry_run and not report.stopped:
        print("Every file matches the card. It is safe to eject it.")
    if log_file:
        print(f"Full record: {log_file}")


class _TerminalLine:
    """One rewritten line in a terminal; nothing at all when output is not a terminal."""

    def __init__(self, stream=None, enabled: bool | None = None) -> None:
        self.stream = stream or sys.stdout
        self.enabled = bool(getattr(self.stream, "isatty", lambda: False)()) if enabled is None else enabled
        self._last = float("-inf")
        self._width = 0

    def update(self, snapshot: Snapshot) -> None:
        if not self.enabled:
            return
        now = time.monotonic()
        if now - self._last < 0.5:
            return
        self._last = now
        parts = [f"Copying {snapshot.name}"]
        if snapshot.total > 1:
            parts.append(f"{snapshot.file_number} of {snapshot.total}")
        parts.append(f"{snapshot.percent}%")
        if snapshot.time_left:
            parts.append(snapshot.time_left)
        line = " · ".join(parts)
        self._width = max(self._width, len(line))
        try:
            self.stream.write("\r" + line.ljust(self._width))
            self.stream.flush()
        except (OSError, ValueError):
            self.enabled = False

    def done(self) -> None:
        if self.enabled and self._width:
            try:
                self.stream.write("\r" + " " * self._width + "\r")
                self.stream.flush()
            except (OSError, ValueError):
                pass
