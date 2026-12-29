"""A camera card that is dying: nothing may be left out without a word.

Most of these use a small fake card in a temporary folder, and a computer that can't
read certain spots of it. They need no root and run anywhere.

The last ones are as real as it gets without breaking a card: Linux can pretend that a
card reader is plugged in, with a bad spot on its card. They need root without being
asked, dosfstools, exfatprogs and the kernel module scsi_debug, so they only run where
AQ_CARD_READER=1 is set: on GitHub, see .github/workflows/ingest-tests.yml.

Run from ingest/:  python3 -m unittest tests.test_dying_card -v
"""

from __future__ import annotations

import builtins
import contextlib
import errno
import getpass
import importlib.machinery
import importlib.util
import io
import json
import os
import subprocess
import time
import unittest
from pathlib import Path
from unittest import mock

from aq_ingest import cli, offload, reading
from tests.test_offload import DAY1, Cards, OffloadTestCase, put

HERE = Path(__file__).resolve().parent
WATCHER = HERE.parent.parent / "system_files/usr/libexec/aquarius-card-offload-watch"

#: What Linux really wrote about a card with a bad spot in the folder with the clips.
BAD_SPOT = """\
sd 1:0:0:0: [sdz] tag#60 FAILED Result: hostbyte=DID_OK driverbyte=DRIVER_OK cmd_age=0s
sd 1:0:0:0: [sdz] tag#60 Add. Sense: Unrecovered read error
critical medium error, dev sdz, sector 3211 op 0x0:(READ) flags 0x3000 phys_seg 1 prio class 2
FAT-fs (sdz1): Directory bread(block 3211) failed
"""


class BadSpot(io.RawIOBase):
    """A file that can't be read from one byte on, for the first few times or for good."""

    def __init__(self, path, at: int, times: float) -> None:
        self.file, self.at, self.times = io.FileIO(path), at, times

    def readable(self) -> bool:
        return True

    def seekable(self) -> bool:
        return True

    def seek(self, *where) -> int:
        return self.file.seek(*where)

    def fileno(self) -> int:
        return self.file.fileno()

    def readinto(self, buffer) -> int:
        room = self.at - self.file.tell()
        if room > 0:
            data = self.file.read(min(room, len(buffer)))
        elif self.times:
            self.times -= 1
            raise OSError(errno.EIO, "Input/output error")
        else:
            data = self.file.read(len(buffer))
        buffer[:len(data)] = data
        return len(data)

    def close(self) -> None:
        self.file.close()
        super().close()


class BrokenOff:
    """A folder that can't be read any further after so many names."""

    def __init__(self, entries, after: int, error: int) -> None:
        self.entries, self.after, self.error = entries, after, error

    def __enter__(self):
        return self

    def __exit__(self, *_) -> None:
        self.entries.close()

    def __iter__(self):
        for number, entry in enumerate(sorted(self.entries, key=lambda e: e.name)):
            if number == self.after:
                break
            yield entry
        raise OSError(self.error, os.strerror(self.error))


@contextlib.contextmanager
def dying(files=None, folders=None, names=(), notes="", mounted=True):
    """A computer that can't read these files (from which byte, how often), folders (after how
    many names) and names, and that has these notes of its own about the drive."""
    files, folders, names = files or {}, folders or {}, set(names)
    real_open, real_scandir, real_lstat, real_stat = builtins.open, os.scandir, Path.lstat, os.stat
    there = [True] if mounted else [True, True, False]  # for the card, for the home folder, and at the end

    def open_it(path, mode="r", *args, **kwargs):
        if path in files and mode == "rb":
            return io.BufferedReader(BadSpot(path, *files[path]))
        return real_open(path, mode, *args, **kwargs)

    def scan(folder="."):
        after, error = folders.get(folder, (None, 0))
        if after == 0:
            raise OSError(error, os.strerror(error))
        return real_scandir(folder) if after is None else BrokenOff(real_scandir(folder), after, error)

    def lstat(path):
        if path in names:
            raise OSError(errno.EIO, "Input/output error")
        return real_lstat(path)

    def ask(*command):
        if command[0] == "findmnt":
            if not (there.pop(0) if len(there) > 1 else there[0]):
                return ""
            home = command[-1] == str(Path.home())
            return json.dumps({"filesystems": [{"source": "/dev/nvme0n1p3" if home else "/dev/sdz1", "target": "/x"}]})
        return {"lsblk": "sdz1\nsdz\n", "systemctl": "@1798500000\n", "journalctl": notes}[command[0]]

    with mock.patch.object(builtins, "open", open_it), mock.patch.object(os, "scandir", scan), \
            mock.patch.object(Path, "lstat", lstat), mock.patch.object(reading, "_ask", ask):
        yield


class DyingTestCase(OffloadTestCase):
    def setUp(self) -> None:
        super().setUp()
        self.card = Cards.nikon(self.tmp)
        self.clips = self.card / "DCIM/100NZ_ZR"

    def arrived(self) -> list[str]:
        return sorted(p.name for p in self.dest.rglob("*") if p.is_file() and not p.name.startswith("offload-"))

    def wrong(self, report) -> dict[str, str]:
        return {r.source.name: r.message for r in report.failures}

    def main(self, *args: str) -> tuple[int, str]:
        with contextlib.redirect_stdout(io.StringIO()) as out, contextlib.redirect_stderr(out):
            code = cli.main(["offload", "--to", str(self.dest), *args])
        return code, out.getvalue()


class FoldersTest(DyingTestCase):
    def test_a_folder_that_cannot_be_opened_is_named_and_the_rest_is_copied(self):
        put(self.card / "DCIM/101NZ_ZR/DSC_0004.MOV", b"mov-four", DAY1)
        with dying(folders={self.clips: (0, errno.EIO)}):
            report = self.run_offload(self.card)
        self.assertEqual(self.arrived(), ["DSC_0004.MOV", "NKSETUP.BIN"])
        self.assertEqual(self.wrong(report), {"100NZ_ZR": "the card or drive has an error there"})
        title, body, urgency = offload.finish_message(report)
        self.assertEqual((title, urgency), ("Something on the card could not be offloaded", "critical"))
        self.assertIn("Do not format it", body)
        self.assertNotIn("eject", body)

    def test_a_folder_that_breaks_off_gives_what_was_read_until_then(self):
        with dying(folders={self.clips: (3, errno.EIO)}):
            report = self.run_offload(self.card)
        self.assertEqual(self.arrived(), ["DSC_0001.NEV", "DSC_0002.MOV", "NKSETUP.BIN"])
        self.assertEqual(list(self.wrong(report)), ["100NZ_ZR"])

    def test_a_card_with_nothing_but_a_broken_folder_is_not_an_empty_card(self):
        phone = Cards.phone(self.tmp)
        with dying(folders={phone / "DCIM/Camera": (0, errno.EIO)}):
            code, said = self.main(str(phone))
        self.assertEqual(code, 1)
        self.assertNotIn("nothing to copy", said)
        self.assertIn("DCIM/Camera", said)
        self.assertIn("Do not format it", said)

    def test_an_empty_card_is_still_an_empty_card(self):
        (self.tmp / "EMPTY/DCIM").mkdir(parents=True)
        with dying(notes="sd 6:0:0:0: [sdz] Asking for cache data failed\n"):
            code, said = self.main(str(self.tmp / "EMPTY"))
        self.assertEqual(code, 2)
        self.assertIn("There is nothing to copy on EMPTY.", said)

    def test_a_card_is_known_by_the_names_that_can_be_read(self):
        with dying(folders={self.card: (2, errno.EIO)}):
            self.assertEqual(offload.detect_card(self.card).kind, "dcim")
        with dying(folders={self.card: (0, errno.EIO)}):
            code, said = self.main(str(self.card))
        self.assertEqual(code, 2)
        self.assertIn("could not be read: the card or drive has an error there. Do not format it.", said)

    def test_a_name_that_ends_with_a_dot(self):
        folder = self.card / "DCIM/Vol. 1."
        folder.mkdir()
        with dying(folders={folder: (0, errno.ENOENT)}):
            report = self.run_offload(self.card)
        self.assertIn("ends with a dot", self.wrong(report)["Vol. 1."])

    def test_a_dry_run_says_so_too(self):
        with dying(folders={self.clips: (0, errno.EIO)}):
            code, said = self.main("--dry-run", str(self.card))
        self.assertEqual(code, 1)
        self.assertIn("1 can't be read", said)

    def test_the_folder_for_what_a_check_of_the_disk_found_is_no_clip(self):
        folder = self.card / "lost+found"
        folder.mkdir()
        with dying(folders={folder: (0, errno.EACCES)}):
            self.assertTrue(self.run_offload(self.card).ok)


class FilesTest(DyingTestCase):
    def test_a_clip_with_a_bad_spot_is_named_and_the_others_are_copied(self):
        with dying(files={self.clips / "DSC_0002.MOV": (300, float("inf"))}):
            code, said = self.main(str(self.card))
        self.assertEqual(code, 1)
        self.assertEqual(self.arrived(), ["DSC_0001.NEV", "DSC_0003.NEV", "NKSETUP.BIN"])
        self.assertIn("the card or drive has an error there", said)
        self.assertIn("another card reader", said)
        self.assertNotIn("safe to eject", said)

    def test_a_spot_that_can_be_read_the_second_time(self):
        with dying(files={self.clips / "DSC_0002.MOV": (300, 1)}):
            report = self.run_offload(self.card)
        self.assertTrue(report.ok, report.summary())
        copy = self.dest / "2026-12-01/NIKON ZR/DCIM/100NZ_ZR/DSC_0002.MOV"
        self.assertEqual(copy.read_bytes(), b"mov-two" * 100)

    def test_a_clip_that_cannot_even_be_asked_for_its_size(self):
        with dying(names=[self.clips / "DSC_0002.MOV"]):
            report = self.run_offload(self.card)
        self.assertEqual(self.arrived(), ["DSC_0001.NEV", "DSC_0003.NEV", "NKSETUP.BIN"])
        self.assertEqual(list(self.wrong(report)), ["DSC_0002.MOV"])

    def test_what_was_copied_before_the_card_died_counts(self):
        self.assertTrue(self.run_offload(self.card).ok)
        with dying(files={self.clips / "DSC_0002.MOV": (0, float("inf"))}):
            report = self.run_offload(self.card)
        self.assertEqual({r.status for r in report.results}, {offload.ALREADY})
        self.assertEqual(self.arrived(), ["DSC_0001.NEV", "DSC_0002.MOV", "DSC_0003.NEV", "NKSETUP.BIN"])

    def test_a_disk_that_is_full_is_not_the_cards_fault(self):
        full = OSError(errno.ENOSPC, "No space left on device")
        with mock.patch.object(offload, "_write_and_hash", side_effect=full):
            report = self.run_offload(self.card)
        body = offload.finish_message(report)[1]
        self.assertIn("Run the offload again.", body)
        self.assertNotIn("card reader", body)


class RedTest(DyingTestCase):
    def test_a_clip_is_completed_in_its_own_reel_once_the_card_can_be_read(self):
        card = Cards.red(self.tmp)
        clip = card / "A001_1201XY.RDM/A001_C001_1201AB.RDC"
        with dying(files={clip / "A001_C001_1201AB_002.R3D": (0, float("inf"))}):
            report = self.run_offload(card)
        self.assertEqual(list(self.wrong(report)), ["A001_C001_1201AB_002.R3D"])
        # Now that piece can be read, and another one can't any more. The first run has that one.
        with dying(files={clip / "A001_C001_1201AB_001.R3D": (5, float("inf"))}):
            report = self.run_offload(card)
        self.assertTrue(report.ok, report.summary())
        self.assertEqual(sorted(p.name for p in self.dest.glob("*/*/*.RDM")), ["A001_1201XY.RDM"] * 2)
        self.assertEqual(self.arrived(), sorted(p.name for p in card.rglob("*") if p.is_file()))

    def test_a_clip_folder_that_breaks_off(self):
        card = Cards.red(self.tmp)
        clip = card / "A001_1201XY.RDM/A001_C001_1201AB.RDC"
        with dying(folders={clip: (1, errno.EIO)}):
            report = self.run_offload(card)
        self.assertEqual(list(self.wrong(report)), ["A001_C001_1201AB.RDC"])
        self.assertEqual(self.arrived(), ["A001_C001_1201AB.RTN", "A001_C002_1202CD_001.R3D"])


class NotesTest(DyingTestCase):
    def test_clips_that_vanish_without_an_error(self):
        # What a card in the FAT format does. No program is told, only the system's notes have it.
        with dying(notes=BAD_SPOT):
            code, said = self.main(str(self.card))
            report = self.run_offload(self.card)
        self.assertEqual(code, 1)
        self.assertIn("clips may be missing", said)
        self.assertNotIn("safe to eject", said)
        title, body, urgency = offload.finish_message(report)
        self.assertEqual((title, urgency), ("NIKON ZR may be breaking", "critical"))
        self.assertIn("another card reader", body)

    def test_a_card_that_looks_empty_but_has_errors(self):
        (self.tmp / "EMPTY/DCIM").mkdir(parents=True)
        with dying(notes=BAD_SPOT):
            code, said = self.main(str(self.tmp / "EMPTY"))
        self.assertEqual(code, 1)
        self.assertIn("Do not format it", said)

    def test_errors_of_a_card_that_was_pulled_out_say_nothing_about_it(self):
        with dying(notes=BAD_SPOT, mounted=False):
            self.assertFalse(self.run_offload(self.card).card_errors)

    def test_which_notes_are_errors(self):
        for note in BAD_SPOT.splitlines()[2:] + [
            "Buffer I/O error on dev sdz1, logical block 12, async page read",
            "I/O error, dev sdz, sector 0 op 0x0:(READ) flags 0x0 phys_seg 1 prio class 2",
            "exFAT-fs (sdz1): error, failed to bmap (inode : 00000000 iblock : 1)",
        ]:
            self.assertTrue(reading.is_error(note, {"sdz", "sdz1"}), note)
        for note in [
            "sd 6:0:0:0: [sdz] Asking for cache data failed",
            "FAT-fs (sdz1): Volume was not properly unmounted. Some data may be corrupt. Please run fsck.",
            "critical target error, dev sdz, sector 0 op 0x3:(DISCARD) flags 0x800 phys_seg 1 prio class 2",
            "critical medium error, dev sdy, sector 3211 op 0x0:(READ) flags 0x3000 phys_seg 1 prio class 2",
            "sdz: sdz1",
        ]:
            self.assertFalse(reading.is_error(note, {"sdz", "sdz1"}), note)

    def test_a_computer_that_says_nothing_about_its_drives(self):
        with mock.patch.object(reading, "_ask", return_value=""):
            self.assertTrue(self.run_offload(self.card).ok)


class OthersTest(DyingTestCase):
    def test_make_editor_ready_says_what_it_could_not_look_at(self):
        with dying(folders={self.clips: (0, errno.EIO)}), contextlib.redirect_stdout(io.StringIO()) as out, \
                contextlib.redirect_stderr(io.StringIO()):
            code = cli.main(["--dry-run", "--json", str(self.card)])
        failed = [r for r in json.loads(out.getvalue())["results"] if r["status"] == "failed"]
        self.assertEqual((code, [Path(r["source"]).name for r in failed]), (1, ["100NZ_ZR"]))
        self.assertIn("the card or drive has an error there", failed[0]["message"])

    def test_the_question_says_it_as_well(self):
        loader = importlib.machinery.SourceFileLoader("watcher", str(WATCHER))
        watcher = importlib.util.module_from_spec(importlib.util.spec_from_loader("watcher", loader))
        loader.exec_module(watcher)
        card = offload.detect_card(self.card)
        self.assertNotIn("Do not format", watcher.question_text(card, offload.summarize_card(self.card))[1])
        with dying(folders={self.clips: (0, errno.EIO)}):
            summary = offload.summarize_card(self.card)
        self.assertIn("Some of it can't be read. Do not format it.", watcher.question_text(card, summary)[1])


@unittest.skipUnless(os.environ.get("AQ_CARD_READER") == "1", "needs a pretended card reader")
class CardReaderTest(OffloadTestCase):
    """A real card as far as Linux knows, with a bad spot in the folder with 300 clips."""

    CLIPS = 300

    def system(self, command: str) -> bytes:
        done = subprocess.run(["sudo", "-n", "sh", "-c", command], capture_output=True, check=False)
        self.assertEqual(done.returncode, 0, f"{command}: {done.stderr.decode()}")
        return done.stdout

    def plug(self) -> None:
        time.sleep(1.1)  # the system's notes are told apart by the second
        self.system(f"echo 3 > /proc/sys/vm/drop_caches; mkdir -p '{self.card}' && "
                    f"mount -o uid={os.getuid()},gid={os.getgid()} {self.disk} '{self.card}'")

    def break_a_card(self, make: str, spot: bytes) -> tuple[offload.Report, offload.Report]:
        """Offload a good card, then the same one with a bad spot."""
        before = set(os.listdir("/sys/block"))
        self.system("modprobe scsi_debug dev_size_mb=96 removable=1 medium_error_count=1 && udevadm settle")
        self.disk = f"/dev/{(set(os.listdir('/sys/block')) - before).pop()}"
        self.card = Path(f"/run/media/{getpass.getuser()}/NIKON ZR")
        self.addCleanup(self.system, f"umount '{self.card}'; rmdir '{self.card}'; modprobe -r scsi_debug")
        self.system(f"{make} {self.disk}")
        self.plug()
        for number in range(1, self.CLIPS + 1):
            put(self.card / f"DCIM/100NIKON/C{number:04}.MOV", f"clip {number}\n".encode() * 40, DAY1)
        put(self.card / "DCIM/101NIKON/C0301.MOV", b"one more", DAY1)
        self.system(f"umount '{self.card}'")
        self.plug()
        good = self.run_offload(self.card)
        self.system(f"umount '{self.card}'")
        sector = self.system(f"cat {self.disk}").index(spot) // 512
        self.system(f"echo {sector} > /sys/module/scsi_debug/parameters/medium_error_start && "
                    "echo 2 > /sys/bus/pseudo/drivers/scsi_debug/opts")
        self.plug()
        self.dest = self.tmp / "Again"
        return good, self.run_offload(self.card)

    def test_fat_where_clips_vanish_from_their_folder(self):
        good, bad = self.break_a_card("mkfs.vfat -I -F 32 -s 1", b"C0150   MOV")
        self.assertTrue(good.ok, good.summary())
        self.assertEqual(good.count(offload.COPIED), self.CLIPS + 1)
        print(f"\nOf {self.CLIPS + 1} clips, {bad.count(offload.COPIED)} arrived. {bad.summary()}")
        self.assertLess(bad.count(offload.COPIED), self.CLIPS + 1)
        self.assertEqual((bad.failures, bad.card_errors, bad.ok), ([], True, False))

    def test_exfat_where_the_folder_cannot_be_opened(self):
        good, bad = self.break_a_card("mkfs.exfat", "C0150.MOV".encode("utf-16le"))
        self.assertTrue(good.ok, good.summary())
        self.assertEqual(good.count(offload.COPIED), self.CLIPS + 1)
        self.assertEqual([r.source.name for r in bad.failures], ["100NIKON"])
        self.assertEqual((bad.count(offload.COPIED), bad.card_errors), (1, True))


if __name__ == "__main__":
    unittest.main()
