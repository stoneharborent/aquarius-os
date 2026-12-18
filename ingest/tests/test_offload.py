"""Card offload — copy a camera card, verify every file, sort it by day.

Every card here is a small fake one built in a temporary folder: the same folder
shapes a Nikon ZR, a RED Komodo-X and a phone write, with a few bytes of made-up
"footage" in each file and timestamps set to chosen days. Nothing needs a real
card, a desktop, ffmpeg or root.

Run from ingest/:  python3 -m unittest tests.test_offload -v
"""

from __future__ import annotations

import contextlib
import datetime as dt
import hashlib
import io
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from aq_ingest import cli, offload

DAY1 = dt.datetime(2026, 12, 1, 14, 0)
DAY2 = dt.datetime(2026, 12, 2, 9, 30)


def put(path: Path, data: bytes, when: dt.datetime) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    stamp = when.timestamp()
    os.utime(path, (stamp, stamp))
    return path


def snapshot_tree(root: Path) -> dict:
    """Everything about a folder that an offload must not change."""
    out = {}
    for dirpath, dirnames, filenames in os.walk(root):
        for name in dirnames + filenames:
            path = Path(dirpath) / name
            st = path.lstat()
            data = path.read_bytes() if path.is_file() else b""
            out[str(path.relative_to(root))] = (st.st_mode, st.st_size, st.st_mtime_ns,
                                                hashlib.sha256(data).hexdigest())
    return out


class Cards:
    """Builders for the three kinds of card the feature was asked for."""

    @staticmethod
    def nikon(root: Path) -> Path:
        card = root / "NIKON ZR"
        put(card / "DCIM/100NZ_ZR/DSC_0001.NEV", b"nraw-one" * 100, DAY1)
        put(card / "DCIM/100NZ_ZR/DSC_0002.MOV", b"mov-two" * 100, DAY1)
        put(card / "DCIM/100NZ_ZR/DSC_0003.NEV", b"nraw-three" * 100, DAY2)
        put(card / "NIKON/NKSETUP.BIN", b"settings", DAY1)
        # Litter a Mac leaves behind. Must not be copied.
        put(card / ".Trashes/501/junk", b"junk", DAY1)
        put(card / "DCIM/100NZ_ZR/._DSC_0001.NEV", b"appledouble", DAY1)
        return card

    @staticmethod
    def red(root: Path) -> Path:
        card = root / "RED_A001"
        reel = card / "A001_1201XY.RDM"
        # Clip 1 starts on day 1 and its second piece is written after midnight.
        put(reel / "A001_C001_1201AB.RDC/A001_C001_1201AB_001.R3D", b"r3d-1a" * 200, DAY1)
        put(reel / "A001_C001_1201AB.RDC/A001_C001_1201AB_002.R3D", b"r3d-1b" * 200,
            DAY2)  # after midnight — must stay with day 1
        put(reel / "A001_C001_1201AB.RDC/A001_C001_1201AB.RTN", b"thumb", DAY1)
        put(reel / "A001_C002_1202CD.RDC/A001_C002_1202CD_001.R3D", b"r3d-2a" * 200, DAY2)
        return card

    @staticmethod
    def phone(root: Path) -> Path:
        card = root / "PHONE"
        put(card / "DCIM/Camera/PXL_0001.mp4", b"phone-video" * 50, DAY1)
        return card


class OffloadTestCase(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp = Path(self._tmp.name)
        self.dest = self.tmp / "Offload"
        env = mock.patch.dict(os.environ, {
            "XDG_STATE_HOME": str(self.tmp / "state"),
            "XDG_CONFIG_HOME": str(self.tmp / "config"),
        })
        env.start()
        self.addCleanup(env.stop)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def run_offload(self, card_root: Path, **kw) -> offload.Report:
        card = offload.detect_card(card_root)
        self.assertIsNotNone(card, f"{card_root} was not recognised as a card")
        return offload.offload(card, self.dest, algorithm=kw.pop("algorithm", "blake2b"), **kw)


class DetectTest(OffloadTestCase):
    def test_each_kind_of_card_is_recognised(self):
        cases = {
            "DCIM": "dcim",
            "NIKON001": "nikon",
            "PRIVATE": "private",
            "A001_1201XY.RDM": "red",
            "dcim": "dcim",  # exFAT cards can come up lower-case
        }
        for folder, kind in cases.items():
            with self.subTest(folder=folder):
                card = self.tmp / f"card-{folder}"
                (card / folder).mkdir(parents=True)
                found = offload.detect_card(card)
                self.assertIsNotNone(found)
                self.assertEqual(found.kind, kind)
                self.assertEqual(found.label, f"card-{folder}")

    def test_real_layouts(self):
        self.assertEqual(offload.detect_card(Cards.nikon(self.tmp)).kind, "nikon")
        self.assertEqual(offload.detect_card(Cards.red(self.tmp)).kind, "red")
        self.assertEqual(offload.detect_card(Cards.phone(self.tmp)).kind, "dcim")

    def test_ordinary_folders_are_not_cards(self):
        (self.tmp / "plain/Documents").mkdir(parents=True)
        (self.tmp / "plain/notes.txt").write_text("x")
        self.assertIsNone(offload.detect_card(self.tmp / "plain"))
        self.assertIsNone(offload.detect_card(self.tmp / "does-not-exist"))
        # A file called DCIM is not a DCIM folder.
        (self.tmp / "filecard").mkdir()
        (self.tmp / "filecard/DCIM").write_text("x")
        self.assertIsNone(offload.detect_card(self.tmp / "filecard"))
        # Only the top level counts: a phone backup deep inside is not a card.
        (self.tmp / "home/Backups/phone/DCIM").mkdir(parents=True)
        self.assertIsNone(offload.detect_card(self.tmp / "home"))


class DateGroupingTest(OffloadTestCase):
    def test_a_card_that_spans_two_days_is_split_by_day(self):
        card = Cards.nikon(self.tmp)
        report = self.run_offload(card)
        self.assertTrue(report.ok, report.summary())
        day1 = self.dest / "2026-12-01" / "NIKON ZR"
        day2 = self.dest / "2026-12-02" / "NIKON ZR"
        self.assertTrue((day1 / "DCIM/100NZ_ZR/DSC_0001.NEV").is_file())
        self.assertTrue((day1 / "DCIM/100NZ_ZR/DSC_0002.MOV").is_file())
        self.assertTrue((day1 / "NIKON/NKSETUP.BIN").is_file())
        self.assertTrue((day2 / "DCIM/100NZ_ZR/DSC_0003.NEV").is_file())
        self.assertFalse((day2 / "DCIM/100NZ_ZR/DSC_0001.NEV").exists())
        self.assertEqual(sorted(report.folders), [day1, day2])

    def test_litter_is_not_copied(self):
        self.run_offload(Cards.nikon(self.tmp))
        names = {p.name for p in self.dest.rglob("*")}
        self.assertNotIn(".Trashes", names)
        self.assertNotIn("._DSC_0001.NEV", names)

    def test_copies_keep_the_cameras_timestamps(self):
        card = Cards.nikon(self.tmp)
        self.run_offload(card)
        src = card / "DCIM/100NZ_ZR/DSC_0001.NEV"
        dst = self.dest / "2026-12-01/NIKON ZR/DCIM/100NZ_ZR/DSC_0001.NEV"
        self.assertEqual(src.stat().st_mtime_ns, dst.stat().st_mtime_ns)


class RedTest(OffloadTestCase):
    def test_a_clip_is_never_split_across_days(self):
        card = Cards.red(self.tmp)
        report = self.run_offload(card)
        self.assertTrue(report.ok, report.summary())
        clip1 = self.dest / "2026-12-01/RED_A001/A001_1201XY.RDM/A001_C001_1201AB.RDC"
        self.assertEqual(
            sorted(p.name for p in clip1.iterdir()),
            ["A001_C001_1201AB.RTN", "A001_C001_1201AB_001.R3D", "A001_C001_1201AB_002.R3D"],
        )
        self.assertFalse((self.dest / "2026-12-02/RED_A001/A001_1201XY.RDM/A001_C001_1201AB.RDC").exists())
        clip2 = self.dest / "2026-12-02/RED_A001/A001_1201XY.RDM/A001_C002_1202CD.RDC"
        self.assertTrue((clip2 / "A001_C002_1202CD_001.R3D").is_file())

    def test_a_different_clip_with_the_same_name_goes_into_a_renamed_reel(self):
        card = Cards.red(self.tmp)
        self.run_offload(card)
        # A second card, same names, different footage (a reel number reused).
        other = self.tmp / "other"
        card2 = other / "RED_A001"
        put(card2 / "A001_1201XY.RDM/A001_C002_1202CD.RDC/A001_C002_1202CD_001.R3D", b"DIFFERENT" * 50, DAY2)
        report = self.run_offload(card2)
        self.assertTrue(report.ok, report.summary())
        moved = self.dest / "2026-12-02/RED_A001/A001_1201XY-2.RDM/A001_C002_1202CD.RDC/A001_C002_1202CD_001.R3D"
        self.assertEqual(moved.read_bytes(), b"DIFFERENT" * 50)
        # The clip folder and file names are untouched; only the reel got the -2.
        self.assertEqual([r.status for r in report.results], [offload.RENAMED])
        original = self.dest / "2026-12-02/RED_A001/A001_1201XY.RDM/A001_C002_1202CD.RDC/A001_C002_1202CD_001.R3D"
        self.assertEqual(original.read_bytes(), b"r3d-2a" * 200)

    def test_an_interrupted_clip_is_finished_on_the_next_run(self):
        card = Cards.red(self.tmp)
        self.run_offload(card)
        piece = self.dest / "2026-12-01/RED_A001/A001_1201XY.RDM/A001_C001_1201AB.RDC/A001_C001_1201AB_002.R3D"
        piece.unlink()
        report = self.run_offload(card)
        self.assertTrue(report.ok)
        statuses = {r.source.name: r.status for r in report.results}
        self.assertEqual(statuses["A001_C001_1201AB_002.R3D"], offload.COPIED)
        self.assertEqual(statuses["A001_C001_1201AB_001.R3D"], offload.ALREADY)
        self.assertFalse((self.dest / "2026-12-01/RED_A001/A001_1201XY-2.RDM").exists())


class SkipAndConflictTest(OffloadTestCase):
    def test_running_twice_copies_nothing_the_second_time(self):
        card = Cards.nikon(self.tmp)
        first = self.run_offload(card)
        before = snapshot_tree(self.dest)
        second = self.run_offload(card)
        self.assertEqual(second.count(offload.COPIED, offload.RENAMED), 0)
        self.assertEqual(second.count(offload.ALREADY), len(first.results))
        # The footage files themselves: not rewritten, not even re-timestamped.
        # (Folders are left out: the manifest beside them is refreshed, which
        # legitimately changes a folder's own modification time.)
        import stat

        def footage(tree):
            return {k: v for k, v in tree.items() if stat.S_ISREG(v[0]) and "offload-" not in k}

        self.assertEqual(footage(snapshot_tree(self.dest)), footage(before))

    def test_a_different_file_with_the_same_name_gets_a_suffix(self):
        card = Cards.phone(self.tmp)
        self.run_offload(card)
        card2 = self.tmp / "second" / "PHONE"
        put(card2 / "DCIM/Camera/PXL_0001.mp4", b"another-video" * 30, DAY1)
        report = self.run_offload(card2)
        folder = self.dest / "2026-12-01/PHONE/DCIM/Camera"
        self.assertEqual((folder / "PXL_0001.mp4").read_bytes(), b"phone-video" * 50)
        self.assertEqual((folder / "PXL_0001-2.mp4").read_bytes(), b"another-video" * 30)
        self.assertEqual(report.results[0].status, offload.RENAMED)
        # And a third run of that second card finds its -2 copy and skips it.
        again = self.run_offload(card2)
        self.assertEqual(again.results[0].status, offload.ALREADY)
        self.assertFalse((folder / "PXL_0001-3.mp4").exists())


class VerifyTest(OffloadTestCase):
    def _corrupting(self, times: int):
        real = offload._write_and_hash
        calls = {"n": 0}

        def write_then_corrupt(src, tmp, algorithm, on_bytes=None):
            checksum = real(src, tmp, algorithm, on_bytes)
            calls["n"] += 1
            if calls["n"] <= times:
                data = bytearray(Path(tmp).read_bytes())
                data[0] ^= 0xFF  # one flipped byte on the destination
                Path(tmp).write_bytes(bytes(data))
            return checksum

        return mock.patch.object(offload, "_write_and_hash", side_effect=write_then_corrupt)

    def test_a_copy_that_never_matches_is_failed_and_not_kept(self):
        card = Cards.phone(self.tmp)
        with self._corrupting(times=99):
            report = self.run_offload(card)
        self.assertFalse(report.ok)
        self.assertEqual(report.results[0].status, offload.FAILED)
        self.assertIn("did not match", report.results[0].message)
        folder = self.dest / "2026-12-01/PHONE/DCIM/Camera"
        self.assertFalse((folder / "PXL_0001.mp4").exists(), "a bad copy was given its real name")
        self.assertEqual(list(folder.iterdir()), [], "a partial copy was left behind")
        title, _body, urgency = offload.finish_message(report)
        self.assertEqual(urgency, "critical")
        self.assertIn("could not be offloaded", title)

    def test_one_bad_read_is_retried(self):
        card = Cards.phone(self.tmp)
        with self._corrupting(times=1):
            report = self.run_offload(card)
        self.assertTrue(report.ok, report.summary())
        self.assertEqual(
            (self.dest / "2026-12-01/PHONE/DCIM/Camera/PXL_0001.mp4").read_bytes(), b"phone-video" * 50
        )

    def test_a_leftover_partial_from_a_crash_is_replaced(self):
        card = Cards.phone(self.tmp)
        final = self.dest / "2026-12-01/PHONE/DCIM/Camera/PXL_0001.mp4"
        put(offload.partial_path(final), b"half", DAY1)
        report = self.run_offload(card)
        self.assertTrue(report.ok)
        self.assertEqual(final.read_bytes(), b"phone-video" * 50)
        self.assertFalse(offload.partial_path(final).exists())


class ManifestTest(OffloadTestCase):
    def test_manifest_and_checksum_list_match_the_footage(self):
        card = Cards.nikon(self.tmp)
        self.run_offload(card)
        folder = self.dest / "2026-12-01/NIKON ZR"
        rows = offload.read_manifest(folder)
        self.assertEqual(
            sorted(r["file"] for r in rows),
            ["DCIM/100NZ_ZR/DSC_0001.NEV", "DCIM/100NZ_ZR/DSC_0002.MOV", "NIKON/NKSETUP.BIN"],
        )
        for row in rows:
            self.assertEqual(row["checksum_type"], "blake2b")
            self.assertEqual(row["checksum"], hashlib.blake2b((folder / row["file"]).read_bytes()).hexdigest())
        # b2sum -c format: "<hex>  <path>"
        lines = (folder / "offload-checksums.b2").read_text().splitlines()
        self.assertEqual(len(lines), 3)
        for line in lines:
            digest, name = line.split("  ", 1)
            self.assertEqual(digest, hashlib.blake2b((folder / name).read_bytes()).hexdigest())

    def test_a_second_card_on_the_same_day_adds_to_the_manifest(self):
        self.run_offload(Cards.phone(self.tmp))
        card2 = self.tmp / "b" / "PHONE"
        put(card2 / "DCIM/Camera/PXL_0002.mp4", b"second" * 10, DAY1)
        self.run_offload(card2)
        rows = offload.read_manifest(self.dest / "2026-12-01/PHONE")
        self.assertEqual(sorted(r["file"] for r in rows),
                         ["DCIM/Camera/PXL_0001.mp4", "DCIM/Camera/PXL_0002.mp4"])

    @unittest.skipUnless(offload.best_algorithm() == "xxh64", "the xxhash library is not installed here")
    def test_xxh64_when_the_library_is_there(self):
        import xxhash

        card = Cards.phone(self.tmp)
        report = offload.offload(offload.detect_card(card), self.dest)
        self.assertEqual(report.algorithm, "xxh64")
        folder = self.dest / "2026-12-01/PHONE"
        line = (folder / "offload-checksums.xxh64").read_text().strip()
        self.assertEqual(line.split("  ")[0], xxhash.xxh64(b"phone-video" * 50).hexdigest())


class CardIsNeverTouchedTest(OffloadTestCase):
    def test_the_card_is_byte_for_byte_and_timestamp_for_timestamp_unchanged(self):
        for build in (Cards.nikon, Cards.red, Cards.phone):
            with self.subTest(card=build.__name__):
                card = build(self.tmp)
                before = snapshot_tree(card)
                self.run_offload(card)
                self.run_offload(card)
                self.assertEqual(snapshot_tree(card), before)

    def test_dry_run_writes_nothing_anywhere(self):
        card = Cards.red(self.tmp)
        before = snapshot_tree(self.tmp)
        report = self.run_offload(card, dry_run=True)
        self.assertEqual(snapshot_tree(self.tmp), before)
        self.assertFalse(self.dest.exists())
        self.assertEqual(report.count(offload.WOULD_COPY), 4)
        self.assertIn("nothing was copied", report.summary())

    def test_dry_run_from_the_command_line_writes_nothing_not_even_the_log(self):
        card = Cards.nikon(self.tmp)
        before = snapshot_tree(self.tmp)
        with contextlib.redirect_stdout(io.StringIO()) as out:
            code = cli.main(["offload", "--dry-run", "--to", str(self.dest), str(card)])
        self.assertEqual(code, 0)
        self.assertIn("would copy", out.getvalue())
        self.assertEqual(snapshot_tree(self.tmp), before)

    def test_refuses_a_destination_on_the_card(self):
        card = Cards.phone(self.tmp)
        with contextlib.redirect_stderr(io.StringIO()) as err:
            code = offload.main(["--to", str(card / "copies"), str(card)])
        self.assertEqual(code, 2)
        self.assertIn("ON the card", err.getvalue())
        self.assertFalse((card / "copies").exists())

    def test_refuses_a_folder_that_is_not_a_card(self):
        (self.tmp / "plain").mkdir()
        with contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(offload.main(["--to", str(self.dest), str(self.tmp / "plain")]), 2)

    def test_not_enough_room_stops_before_copying_anything(self):
        card = Cards.nikon(self.tmp)
        with mock.patch.object(offload, "_free_space", return_value=10):
            report = self.run_offload(card)
        self.assertIn("Not enough room", report.stopped)
        self.assertFalse(self.dest.exists())


class CommandLineTest(OffloadTestCase):
    def test_full_run_through_aq_ingest(self):
        card = Cards.nikon(self.tmp)
        with contextlib.redirect_stdout(io.StringIO()) as out:
            code = cli.main(["offload", "--to", str(self.dest), str(card)])
        self.assertEqual(code, 0)
        self.assertIn("safe to eject", out.getvalue())
        log = Path(os.environ["XDG_STATE_HOME"]) / "aquarius/ingest.log"
        self.assertIn("offload", log.read_text())

    def test_then_editor_ready_runs_make_editor_ready_on_the_day_folders(self):
        card = Cards.phone(self.tmp)
        with mock.patch.object(cli, "main", wraps=cli.main) as spy, \
                mock.patch("aq_ingest.runner.process_one") as process_one, \
                contextlib.redirect_stdout(io.StringIO()):
            process_one.return_value = mock.MagicMock(status="up to date", output=None, message="",
                                                      flags=(), source=Path("x"))
            offload.main(["--then-editor-ready", "--to", str(self.dest), str(card)])
        editor_calls = [c.args[0] for c in spy.call_args_list]
        self.assertEqual(editor_calls, [[str(self.dest / "2026-12-01/PHONE")]])

    def test_auto_on_off_status(self):
        with mock.patch.object(offload, "_systemctl") as systemctl, \
                contextlib.redirect_stdout(io.StringIO()) as out:
            systemctl.return_value = mock.MagicMock(stdout="active\n")
            self.assertTrue(offload.auto_is_on())
            self.assertEqual(offload.main(["auto", "off"]), 0)
            self.assertFalse(offload.auto_is_on())
            self.assertTrue(offload.auto_flag_path().is_file())
            self.assertEqual(offload.main(["auto", "status"]), 0)
            self.assertIn("Off", out.getvalue())
            self.assertEqual(offload.main(["auto", "on"]), 0)
            self.assertTrue(offload.auto_is_on())
        started = [c.args for c in systemctl.call_args_list]
        self.assertIn(("stop", offload.AUTO_SERVICE), started)
        self.assertIn(("start", offload.AUTO_SERVICE), started)


class NotificationTest(OffloadTestCase):
    def test_success_says_verified_and_safe_to_eject(self):
        report = self.run_offload(Cards.phone(self.tmp))
        title, body, urgency = offload.finish_message(report)
        self.assertEqual(title, "PHONE is offloaded and verified")
        self.assertIn("eject", body)
        self.assertEqual(urgency, "normal")

    def test_the_notifier_sends_start_and_finish(self):
        sent = []

        def sender(argv, timeout):
            sent.append(argv)
            return mock.MagicMock(returncode=0, stdout="7\n", stderr="")

        notifier = offload.OffloadNotifier(sender=sender, program="notify-send",
                                           help_text="--hint --action")
        card = offload.detect_card(Cards.phone(self.tmp))
        notifier.offload_start(card, 1, 550, self.dest)
        report = offload.offload(card, self.dest, algorithm="blake2b")
        notifier.offload_finish(report, offer_open=False)
        self.assertIn("Offloading PHONE", sent[0])
        self.assertIn("--hint=string:x-canonical-private-synchronous:aq-ingest-offload", sent[0])
        self.assertIn("PHONE is offloaded and verified", sent[-1])
        self.assertIn("--replace-id", sent[-1])


if __name__ == "__main__":
    unittest.main()
