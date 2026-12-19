#!/usr/bin/python3
# =============================================================================
# test-modes.py — does Normal really put everything back?
# =============================================================================
# PLAIN ENGLISH
#
# Edit Mode and Play Mode change a handful of settings; Normal must put every
# one of them back EXACTLY — including "you had never touched it", which is
# different from "it was set to the default". This test runs the real logic of
# /usr/libexec/aquarius-mode against a FAKE computer: fake GNOME settings, a
# fake power profile, fake services. Nothing on the machine running the test is
# changed, and no password, screen or network is needed.
#
# What it defends, in order of how much it would hurt to get wrong:
#   1. Edit → Normal puts back every value, and "never set" stays never set.
#   2. Edit → Play → Normal lands where you were before EDIT, not before Play.
#   3. A restart in the middle (the runtime folder emptied) is tidied up at the
#      next login; a login with the mode still on leaves it alone.
#   4. Background jobs that waited are started once on the way back.
#   5. Your own ~/.config preset overrides the shipped one line by line.
#   6. The notification is sent BEFORE Do Not Disturb goes on.
#
#   Run it:  python3 tests/test-modes.py
#            python3 tests/test-modes.py /usr/libexec/aquarius-mode
#
# The build runs it against the copy inside the finished image (86-modes.sh).
# =============================================================================
import os
import pathlib
import runpy
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
DEFAULT = ROOT / "system_files/usr/libexec/aquarius-mode"
TARGET = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT
PRESETS = (ROOT / "system_files/usr/share/aquarius/modes"
           if TARGET == DEFAULT else pathlib.Path("/usr/share/aquarius/modes"))
sys.argv = sys.argv[:1]


class FakeSystem:
    """A pretend computer. Settings hold raw dconf text, or None for 'never set'."""

    def __init__(self, power="balanced", banners=None, downloads=None,
                 profiles=("performance", "balanced", "power-saver")):
        self.settings = {"show-banners": banners, "download-updates": downloads}
        self.power = power
        self.profiles = list(profiles)
        self.active = set()
        self.skipped = set()
        self.started = []
        self.events = []

    def setting_get(self, setting):
        return self.settings[setting[1]]

    def setting_set(self, setting, value):
        self.settings[setting[1]] = value
        self.events.append(("set", setting[1], value))
        return True

    def setting_exists(self, setting):
        return True

    def power_get(self):
        return self.power

    def power_list(self):
        return self.profiles

    def power_set(self, profile):
        if profile not in self.profiles:
            return False
        self.power = profile
        return True

    def unit_start(self, unit, block=True):
        self.started.append(unit)
        if unit == M["KEEP_AWAKE_UNIT"]:
            self.active.add(unit)
        return True

    def unit_restart(self, unit):
        return self.unit_start(unit)

    def unit_stop(self, unit):
        self.active.discard(unit)
        return True

    def unit_active(self, unit):
        return unit in self.active

    def unit_was_skipped(self, unit):
        return unit in self.skipped

    def notify(self, title, body, icon):
        self.events.append(("notify", title, body))
        return True


class ModeTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        base = pathlib.Path(self.tmp.name)
        self.env = {
            "HOME": str(base / "home"),
            "XDG_RUNTIME_DIR": str(base / "run"),
            "XDG_STATE_HOME": str(base / "state"),
            "XDG_CONFIG_HOME": str(base / "config"),
        }
        self.old = {k: os.environ.get(k) for k in self.env}
        os.environ.update(self.env)
        (base / "run").mkdir()

    def tearDown(self):
        for k, v in self.old.items():
            if v is None:
                os.environ.pop(k, None)
            else:
                os.environ[k] = v
        self.tmp.cleanup()

    def restart(self):
        """What a restart does: the runtime folder is gone, the rest stays."""
        run = pathlib.Path(self.env["XDG_RUNTIME_DIR"]) / "aquarius"
        for f in run.glob("*"):
            f.unlink()

    # 1 ----------------------------------------------------------------------
    def test_edit_then_normal_restores_everything_exactly(self):
        s = FakeSystem(power="power-saver", banners=None, downloads="true")
        M["enter"]("edit", s)
        self.assertEqual(s.power, "performance")
        self.assertEqual(s.settings["show-banners"], "false")
        self.assertEqual(s.settings["download-updates"], "false")
        self.assertTrue(M["hold_file"]().exists())
        self.assertIn(M["KEEP_AWAKE_UNIT"], s.active)
        self.assertEqual(M["current_mode"](), "edit")

        M["leave"](s)
        self.assertEqual(s.power, "power-saver")
        self.assertIsNone(s.settings["show-banners"], "never-set must be RESET, not written")
        self.assertEqual(s.settings["download-updates"], "true")
        self.assertFalse(M["hold_file"]().exists())
        self.assertNotIn(M["KEEP_AWAKE_UNIT"], s.active)
        self.assertIsNone(M["current_mode"]())
        self.assertFalse(M["saved_file"]().exists())

    # 2 ----------------------------------------------------------------------
    def test_switching_modes_keeps_the_original_before(self):
        s = FakeSystem(power="balanced", banners="true", downloads=None)
        M["enter"]("edit", s)
        M["enter"]("play", s)
        self.assertEqual(M["current_mode"](), "play")
        self.assertEqual(M["read_saved"]()["values"]["power_profile"], "balanced")
        M["leave"](s)
        self.assertEqual(s.power, "balanced")
        self.assertEqual(s.settings["show-banners"], "true")
        self.assertIsNone(s.settings["download-updates"])

    def test_edit_and_play_differ_only_in_keep_awake(self):
        e, p = M["load_preset"]("edit"), M["load_preset"]("play")
        self.assertEqual(e["awake"], "suspend")
        self.assertEqual(p["awake"], "screen")
        for key in ("power", "quiet", "hold", "pause_downloads"):
            self.assertEqual(e[key], p[key], key)

    # 3 ----------------------------------------------------------------------
    def test_restart_in_a_mode_is_tidied_at_login(self):
        s = FakeSystem(power="balanced", banners=None, downloads=None)
        M["enter"]("play", s)
        self.restart()
        s.active.clear()
        M["login"](s)
        self.assertEqual(s.power, "balanced")
        self.assertIsNone(s.settings["show-banners"])
        self.assertFalse(M["saved_file"]().exists())

    def test_login_with_mode_still_on_keeps_it_and_rewakes(self):
        s = FakeSystem()
        M["enter"]("play", s)
        s.active.clear()          # the session ended the keep-awake service
        M["login"](s)
        self.assertEqual(M["current_mode"](), "play")
        self.assertEqual(s.power, "performance")
        self.assertIn(M["KEEP_AWAKE_UNIT"], s.active)

    def test_login_with_nothing_saved_does_nothing(self):
        s = FakeSystem(power="power-saver")
        M["login"](s)
        self.assertEqual(s.power, "power-saver")
        self.assertEqual(s.events, [])

    # 4 ----------------------------------------------------------------------
    def test_skipped_jobs_run_once_on_normal(self):
        s = FakeSystem()
        M["enter"]("edit", s)
        s.skipped.add("aquarius-brew-update.service")
        M["leave"](s)
        self.assertIn("aquarius-brew-update.service", s.started)
        self.assertNotIn("aquarius-resolve-update-check.service", s.started)

    # 5 ----------------------------------------------------------------------
    def test_own_preset_overrides_line_by_line(self):
        own = pathlib.Path(self.env["XDG_CONFIG_HOME"]) / "aquarius/modes"
        own.mkdir(parents=True)
        (own / "edit.conf").write_text("# mine\nPOWER_PROFILE=keep\nQUIET_NOTIFICATIONS=no\n")
        p = M["load_preset"]("edit")
        self.assertEqual(p["power"], "keep")
        self.assertFalse(p["quiet"])
        self.assertTrue(p["hold"], "lines not in my file come from the shipped preset")
        s = FakeSystem(power="balanced", banners="true")
        M["enter"]("edit", s)
        self.assertEqual(s.power, "balanced")
        self.assertEqual(s.settings["show-banners"], "true")

    def test_unknown_mode_is_refused(self):
        with self.assertRaises(KeyError):
            M["load_preset"]("turbo")

    def test_missing_performance_profile_is_reported_not_faked(self):
        s = FakeSystem(power="balanced", profiles=("balanced", "power-saver"))
        out = M["enter"]("edit", s)
        self.assertEqual(s.power, "balanced")
        self.assertTrue(any("does not offer" in line for line in out))
        M["leave"](s)
        self.assertEqual(s.power, "balanced")

    # 6 ----------------------------------------------------------------------
    def test_notification_comes_before_do_not_disturb(self):
        s = FakeSystem()
        M["enter"]("edit", s, notify=True)
        order = [e[0] if e[0] == "notify" else e[1] for e in s.events]
        self.assertLess(order.index("notify"), order.index("show-banners"))
        s.events.clear()
        M["leave"](s, notify=True)
        order = [e[0] if e[0] == "notify" else e[1] for e in s.events]
        self.assertLess(order.index("show-banners"), order.index("notify"))

    def test_keep_awake_never_blocks_a_chosen_suspend(self):
        for kind in ("suspend", "screen"):
            argv = M["keep_awake_argv"](kind)
            self.assertIn("--what=idle", argv)
            self.assertFalse(any(a.startswith("--what=") and "sleep" in a for a in argv))

    def test_status_reads_plainly(self):
        s = FakeSystem()
        self.assertIn("Normal", M["status"](s)[0])
        M["enter"]("edit", s)
        self.assertIn("Edit Mode is ON", M["status"](s)[0])


if __name__ == "__main__":
    os.environ["AQ_MODES_DIR"] = str(PRESETS)
    M = runpy.run_path(str(TARGET))
    unittest.main(verbosity=2)
