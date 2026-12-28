#!/usr/bin/env python3
"""Does "Switch to Desktop" really end Game Mode? Runs the real program with
pretend system commands, so it changes nothing:  python3 tests/test-session-select.py
"""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

REPO = Path(__file__).resolve().parents[1]
PROGRAM = REPO / 'system_files/usr/libexec/os-session-select'
LOG = 'echo "$(basename "$0") $*" >> "$AQ_TEST_LOG"\n'


class SessionSelect(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.bin = self.root / 'bin'
        self.sessions = self.root / 'sessions'
        self.running = self.root / 'running'
        for folder in (self.bin, self.sessions, self.running):
            folder.mkdir()
        for name in ('gnome', 'miracleos', 'gamescope-session-steam'):
            (self.sessions / f'{name}.desktop').write_text('[Desktop Entry]\n')
        self.log = self.root / 'log'
        self.log.touch()
        self.program('id', 'echo 1000\n')
        self.program('logger', '')
        self.program('pkexec', LOG)
        self.program('loginctl', LOG)
        self.program('aquarius-session-root', '')
        self.program('timeout', 'shift; exec "$@"\n')
        self.program('steam', LOG + 'rm -f "$AQ_TEST_RUNNING/steam"\n')
        # pgrep -x NAME
        self.program('pgrep', '[ -e "$AQ_TEST_RUNNING/$2" ]\n')
        # What is running is a file in one folder. Stopping the graphical session
        # takes Game Mode with it, as BindsTo= does.
        self.program('systemctl', '''shift
case "$1" in
    is-active) [ -e "$AQ_TEST_RUNNING/$3" ] ;;
    cat) exit 0 ;;
    show-environment) echo "XDG_CURRENT_DESKTOP=$AQ_TEST_MANAGER_SAYS" ;;
    stop) ''' + LOG + '''rm -f "$AQ_TEST_RUNNING"/*.target "$AQ_TEST_RUNNING"/*.service ;;
esac
''')
        text = PROGRAM.read_text()
        for old, new in (('/usr/libexec/aquarius-session-root', self.bin / 'aquarius-session-root'),
                         ('/usr/share/wayland-sessions', self.sessions)):
            self.assertIn(f'="{old}"', text)
            text = text.replace(f'="{old}"', f'="{new}"')
        self.under_test = self.root / 'os-session-select'
        self.under_test.write_text(text)

    def program(self, name, body):
        path = self.bin / name
        path.write_text('#!/bin/bash\n' + body)
        path.chmod(0o755)

    def ask(self, word, desktop='', manager=''):
        env = {'PATH': f'{self.bin}:/usr/bin:/bin', 'HOME': str(self.root), 'USER': 'someone',
               'AQ_TEST_LOG': str(self.log), 'AQ_TEST_RUNNING': str(self.running), 'AQ_TEST_MANAGER_SAYS': manager}
        if desktop:
            env['XDG_CURRENT_DESKTOP'] = desktop
        done = subprocess.run(['bash', str(self.under_test), word], env=env,
                              capture_output=True, text=True, timeout=30)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        return done.stdout

    def game_mode(self):
        for name in ('steam', 'gamescope-session-plus@steam.service', 'graphical-session.target'):
            (self.running / name).touch()

    def test_leaves_game_mode_whatever_the_note_says(self):
        # "GNOME" is what the MacBook Neo had, and it got stuck (2026-12-27).
        for desktop, manager in (('gamescope', ''), ('GNOME', ''), ('', 'GNOME'),
                                 ('MiracleOS:GNOME', ''), ('', '')):
            for shell in (False, True):
                with self.subTest(desktop=desktop, manager=manager, shell=shell):
                    self.log.write_text('')
                    self.game_mode()
                    if shell:
                        (self.running / 'gnome-shell').touch()
                    out = self.ask('plasma', desktop, manager)
                    self.assertIn("from 'Game Mode'", out)
                    self.assertIn('steam -shutdown', self.log.read_text())
                    self.assertIn('set-session someone gnome', self.log.read_text())
                    self.assertFalse((self.running / 'gamescope-session-plus@steam.service').exists())

    def test_goes_back_to_the_desktop_it_came_from(self):
        for desktop, session in (('MiracleOS:GNOME', 'miracleos'), ('GNOME', 'gnome')):
            with self.subTest(session):
                self.log.write_text('')
                self.ask('gamescope', desktop)
                self.assertIn('set-session someone gamescope-session-steam', self.log.read_text())
                self.assertNotIn('systemctl', self.log.read_text())  # the caller ends the desktop
                self.game_mode()
                self.ask('plasma', 'gamescope')
                self.assertIn(f'set-session someone {session}', self.log.read_text())

    def test_a_desktop_that_is_gone(self):
        self.ask('gamescope', 'MiracleOS:GNOME')
        (self.sessions / 'miracleos.desktop').unlink()
        self.game_mode()
        self.ask('desktop', 'gamescope')
        self.assertIn('set-session someone gnome', self.log.read_text())

    def test_the_button_on_the_desktop_only_closes_steam(self):
        (self.running / 'steam').touch()
        (self.running / 'graphical-session.target').touch()
        self.ask('plasma', 'GNOME')
        self.assertEqual(self.log.read_text(), 'steam -shutdown\n')
        self.assertTrue((self.running / 'graphical-session.target').exists())


if __name__ == '__main__':
    unittest.main()
