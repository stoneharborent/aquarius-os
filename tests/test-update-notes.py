#!/usr/bin/python3
# =============================================================================
# test-update-notes.py — does "What's New" show the right changes?
# =============================================================================
# PLAIN ENGLISH
#
# The What's New window decides what to show from three pieces of text: what
# the system says is booted and what is waiting (`rpm-ostree status --json`),
# the release notes inside both versions, and the list of programs that differ
# (`rpm-ostree db diff --format=json`). This test feeds it canned copies of all
# three — kept beside this file as rpm-ostree-*.fixture — with no real system,
# no screen and no password, and checks:
#
#   * a STAGED update, a PENDING one and NO update are each told apart
#   * the folder the new version's notes are read from is built exactly from
#     osname / checksum / serial, and a strange answer can never point elsewhere
#   * only the changes NEWER than the version you have are listed
#   * the package counts and the notable programs (kernel, Mesa, ...) are right
#
# It also tests build_files/release-notes-source.py, the part that turns git
# history into those notes, on canned `git log` output.
#
#   Run it:  python3 tests/test-update-notes.py
#            python3 tests/test-update-notes.py /usr/libexec/aquarius-update-notes
#
# The build runs it against the copy inside the finished image (77-update-notes.sh).
# =============================================================================
import json
import pathlib
import runpy
import sys
import unittest

HERE = pathlib.Path(__file__).resolve().parent
REPO = HERE.parent
DEFAULT = REPO / "system_files/usr/libexec/aquarius-update-notes"
TARGET = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT
sys.argv = sys.argv[:1]

# The program imports GTK only inside gui(), so loading it here is safe.
N = runpy.run_path(str(TARGET))

# The history reader is a build-machine tool. Inside the image build it is at
# /ctx/build_files; in a checkout it is next door. Skip its tests if absent.
SOURCE_PATH = None
for candidate in (REPO / "build_files/release-notes-source.py",
                  pathlib.Path("/ctx/build_files/release-notes-source.py")):
    if candidate.exists():
        SOURCE_PATH = candidate
        break
S = runpy.run_path(str(SOURCE_PATH)) if SOURCE_PATH else None

A = "a" * 64
B = "b" * 64


def fixture(name):
    return (HERE / name).read_text()


def notes(commit, changes, built="2026-12-10T12:00:00Z", commit_date=""):
    return {"schema": 1, "available": bool(changes), "version-pretty": "AquariusOS 45 (%s)" % built[:10],
            "commit": commit, "commit-date": commit_date, "built": built,
            "changes": [{"commit": c, "date": d, "subject": s, "pr": p} for c, d, s, p in changes]}


SHA = ["%040x" % i for i in range(1, 8)]
NEW = notes(SHA[0], [
    (SHA[0], "2026-12-18T10:00:00Z", "What's New window", 50),
    (SHA[1], "2026-12-16T10:00:00Z", "Snapshots", 48),
    (SHA[2], "2026-12-12T10:00:00Z", "Card offload", 47),
    (SHA[3], "2026-12-09T10:00:00Z", "Quick Look with Sushi", 45),
    (SHA[4], "2026-12-01T10:00:00Z", "GNOME 51 defaults", 40),
], built="2026-12-18T11:00:00Z", commit_date="2026-12-18T10:00:00Z")


class ReadingTheStatus(unittest.TestCase):
    def test_staged(self):
        status = N["parse_status"](0, fixture("rpm-ostree-status-staged.fixture"))
        self.assertEqual(status["kind"], N["STAGED"])
        self.assertEqual(status["next"]["checksum"], B)
        self.assertEqual(status["next"]["serial"], 0)
        self.assertEqual(status["next"]["osname"], "default")
        self.assertEqual(status["booted"]["checksum"], A)

    def test_pending_not_staged(self):
        status = N["parse_status"](0, fixture("rpm-ostree-status-pending.fixture"))
        self.assertEqual(status["kind"], N["PENDING"])
        self.assertEqual(status["next"]["checksum"], B)
        self.assertEqual(status["next"]["serial"], 1)

    def test_nothing_waiting_ignores_the_rollback_entry(self):
        status = N["parse_status"](0, fixture("rpm-ostree-status-none.fixture"))
        self.assertIsNone(status["next"])
        self.assertIsNone(status["kind"])
        self.assertEqual(status["booted"]["checksum"], A)

    def test_unreadable(self):
        for code, out in ((1, fixture("rpm-ostree-status-staged.fixture")), (0, ""),
                          (0, "{nope"), (0, "[]"), (0, json.dumps({"deployments": [{"staged": True}]}))):
            self.assertIsNone(N["parse_status"](code, out), out[:30])


class WhereTheNewNotesAre(unittest.TestCase):
    def test_path_from_osname_checksum_serial(self):
        status = N["parse_status"](0, fixture("rpm-ostree-status-staged.fixture"))
        self.assertEqual(N["deployment_root"](status["next"]),
                         "/ostree/deploy/default/deploy/%s.0" % B)
        pending = N["parse_status"](0, fixture("rpm-ostree-status-pending.fixture"))
        self.assertEqual(N["deployment_root"](pending["next"]),
                         "/ostree/deploy/default/deploy/%s.1" % B)

    def test_strange_answers_point_nowhere(self):
        good = {"osname": "default", "checksum": B, "serial": 0}
        for bad in ({"osname": "../etc"}, {"osname": ".."}, {"osname": ""},
                    {"checksum": "../../x"}, {"checksum": "B" * 64}, {"checksum": "b" * 63},
                    {"serial": None}, {"serial": -1}, {"serial": "0"}):
            dep = dict(good, **bad)
            self.assertIsNone(N["deployment_root"](dep), bad)
        self.assertIsNone(N["deployment_root"](None))

    def test_notes_on_disk_are_read(self):
        import tempfile, os
        with tempfile.TemporaryDirectory() as tmp:
            dep = {"osname": "default", "checksum": B, "serial": 0}
            root = N["deployment_root"](dep, deploy_dir=tmp)
            path = os.path.join(root, N["NOTES_REL"])
            os.makedirs(os.path.dirname(path))
            with open(path, "w") as handle:
                json.dump(NEW, handle)
            with open(path) as handle:
                self.assertEqual(N["parse_notes"](handle.read())["commit"], SHA[0])


class WhichChangesAreNew(unittest.TestCase):
    def test_since_the_booted_commit(self):
        booted = notes(SHA[3], [])
        entries, how = N["changes_since"](N["parse_notes"](json.dumps(NEW)), booted)
        self.assertEqual(how, N["SINCE_COMMIT"])
        self.assertEqual([e["pr"] for e in entries], [50, 48, 47])

    def test_same_commit_means_no_changes(self):
        entries, how = N["changes_since"](NEW, notes(SHA[0], []))
        self.assertEqual((entries, how), ([], N["SAME"]))

    def test_unknown_commit_falls_back_to_the_build_date(self):
        booted = notes("f" * 40, [], built="2026-12-13T00:00:00Z")
        entries, how = N["changes_since"](NEW, booted)
        self.assertEqual(how, N["SINCE_DATE"])
        self.assertEqual([e["pr"] for e in entries], [50, 48])

    def test_commit_date_is_preferred_over_build_date(self):
        booted = notes("f" * 40, [], built="2026-12-20T00:00:00Z", commit_date="2026-12-10T00:00:00+00:00")
        entries, _how = N["changes_since"](NEW, booted)
        self.assertEqual([e["pr"] for e in entries], [50, 48, 47])

    def test_no_booted_notes_shows_everything_honestly(self):
        entries, how = N["changes_since"](NEW, None)
        self.assertEqual(how, N["UNKNOWN_BASE"])
        self.assertEqual(len(entries), 5)

    def test_new_version_without_notes(self):
        unavailable = {"schema": 1, "available": False, "changes": [], "reason": "x"}
        self.assertEqual(N["changes_since"](unavailable, notes(SHA[3], [])), ([], N["NO_NOTES"]))
        self.assertEqual(N["changes_since"](None, notes(SHA[3], [])), ([], N["NO_NOTES"]))

    def test_bad_notes_are_rejected(self):
        for text in ("", "{", "[]", json.dumps({"changes": "x"})):
            self.assertIsNone(N["parse_notes"](text))
        cleaned = N["parse_notes"](json.dumps({"changes": [{"subject": "no commit"}, "x",
                                                            {"subject": "ok", "commit": SHA[0], "pr": "7"}]}))
        self.assertEqual(len(cleaned["changes"]), 1)
        self.assertIsNone(cleaned["changes"][0]["pr"])


class WhichProgramsChanged(unittest.TestCase):
    def setUp(self):
        self.diff = N["parse_pkg_diff"](0, fixture("rpm-ostree-db-diff.fixture"))

    def test_counts(self):
        self.assertEqual(len(self.diff["added"]), 1)
        self.assertEqual(len(self.diff["removed"]), 1)
        self.assertEqual(len(self.diff["upgraded"]), 8)
        self.assertEqual(len(self.diff["downgraded"]), 1)
        self.assertEqual(N["summary_counts"](self.diff),
                         "8 updated, 1 added, 1 removed, 1 went back a version")

    def test_notable(self):
        lines = dict(N["notable_changes"](self.diff))
        self.assertEqual(lines["Linux kernel"], "6.17.1 → 6.17.4")
        self.assertEqual(lines["Graphics drivers (Mesa)"], "25.3.1 → 25.3.2")
        self.assertEqual(lines["GNOME Shell (the desktop)"], "51.1 → 51.2")
        self.assertEqual(lines["FFmpeg (video and audio codecs)"], "8.0 → 8.0.1")
        self.assertEqual(lines["PipeWire (sound and screen sharing)"], "1.6.1 → 1.6.0")
        self.assertEqual(lines["Flatpak (the app system)"], "1.16.1 → 1.16.2")
        self.assertNotIn("NVIDIA driver", lines)
        self.assertNotIn("Mutter (the window manager)", lines)

    def test_nvidia_names(self):
        diff = {"added": [{"name": "kmod-nvidia", "old": "", "new": "590.1-1"}],
                "removed": [], "upgraded": [], "downgraded": []}
        self.assertEqual(N["notable_changes"](diff), [("NVIDIA driver", "new: 590.1-1")])

    def test_unreadable_diff(self):
        for code, out in ((1, fixture("rpm-ostree-db-diff.fixture")), (0, ""), (0, "{"), (0, "{}")):
            self.assertIsNone(N["parse_pkg_diff"](code, out))
        self.assertEqual(N["notable_changes"](None), [])


class TheWords(unittest.TestCase):
    def test_print_staged(self):
        import io
        model = {"status-readable": True, "kind": N["STAGED"], "current": "AquariusOS 45 (20261210)",
                 "new": "AquariusOS 45 (20261218)", "booted_notes": None, "new_notes": NEW,
                 "changes": NEW["changes"][:2], "how": N["SINCE_COMMIT"],
                 "diff": N["parse_pkg_diff"](0, fixture("rpm-ostree-db-diff.fixture")), "log": []}
        out = io.StringIO()
        N["print_model"](model, out)
        text = out.getvalue()
        self.assertIn("Update ready", text)
        self.assertIn("New version:  AquariusOS 45 (20261218)", text)
        self.assertIn("What's New window", text)
        self.assertIn("#50", text)
        self.assertIn("Linux kernel: 6.17.1 → 6.17.4", text)

    def test_up_to_date_headline(self):
        title, _ = N["headline"]({"kind": None, "status-readable": True})
        self.assertTrue(title.startswith("You're up to date"))

    def test_viewing_never_elevates(self):
        source = TARGET.read_text()
        self.assertNotIn('"pkexec"', source)
        self.assertNotIn("sudo ", source)


@unittest.skipIf(S is None, "release-notes-source.py not available here")
class TheHistoryReader(unittest.TestCase):
    def log(self, *commits):
        return "".join(S["FIELD"].join(c) + S["RECORD"] + "\n" for c in commits)

    def test_merge_commits_use_the_pull_request_title(self):
        text = self.log(
            (SHA[0], "2026-12-17T14:04:31-08:00",
             "Merge pull request #45 from stoneharborent/fix/f45-port-sushi",
             "\nFedora 45: bring over Quick Look (Sushi)\n"),
            (SHA[1], "2026-12-16T10:00:00Z", "Quick Look with Sushi (#44)", ""),
            (SHA[2], "2026-12-15T10:00:00Z", "Merge pull request #43 from owner/feat/x", ""),
            (SHA[3], "2026-12-14T10:00:00Z", "Plain commit on the main line", "body\n"),
        )
        entries = S["parse_log"](text)
        self.assertEqual([(e["subject"], e["pr"]) for e in entries], [
            ("Fedora 45: bring over Quick Look (Sushi)", 45),
            ("Quick Look with Sushi", 44),
            ("Changes from feat/x", 43),
            ("Plain commit on the main line", None),
        ])
        self.assertEqual(entries[0]["commit"], SHA[0])

    def test_garbage_is_skipped(self):
        self.assertEqual(S["parse_log"](""), [])
        self.assertEqual(S["parse_log"]("not a log at all"), [])


if __name__ == "__main__":
    unittest.main(verbosity=2)
