#!/usr/bin/python3
"""Tests for leaving Steam's games out of the snapshots, on a real btrfs disk in a file.

    sudo python3 tests/test-mac-games-apart.py

Mounting that disk needs root. The program itself runs as an ordinary person, as it
does on a Mac. The disk has a small Steam folder with everything in it that could go
wrong. Takes about two minutes: the power goes at every single step, both ways.
"""
import ctypes
import fcntl
import hashlib
import importlib.machinery
import importlib.util
import itertools
import os
import pathlib
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import traceback
import unittest

REPO = pathlib.Path(__file__).resolve().parents[1]
PROGRAM = REPO / "mac_files/system/usr/libexec/aquarius-mac-games-apart"
# The line that the build puts into /usr/bin/steam.
OUR_LINE = next(line.rstrip("\\") for line in (REPO / "build_files/68-mac-gaming.sh").read_text().splitlines()
                if line.startswith("/usr/libexec/aquarius-mac-games-apart "))
sys.dont_write_bytecode = True
LOADER = importlib.machinery.SourceFileLoader("apart", str(PROGRAM))
apart = importlib.util.module_from_spec(importlib.util.spec_from_loader("apart", LOADER))
LOADER.exec_module(apart)

PERSON = 1000
CUT = 99
SAVE = "steamapps/compatdata/1817230/pfx/drive_c/users/steamuser/Saved Games/save.sav"
GAME = "steamapps/common/Hi-Fi RUSH"
TOOL = "steamapps/common/Proton 11.0 (ARM64)"
WORKING = [f"steamapps/{name}" for name in ("downloading", "temp", "shadercache")]


def do(*command, **options):
    return subprocess.run(command, check=True, capture_output=True, text=True, **options).stdout


def no_cow(path):
    """Whether btrfs changes this file in place, instead of writing each change somewhere else (chattr +C)."""
    descriptor = os.open(path, os.O_RDONLY)
    try:
        return bool(int.from_bytes(fcntl.ioctl(descriptor, 0x80086601, bytes(8)), sys.byteorder) & 0x800000)
    finally:
        os.close(descriptor)


def pretend(steam):
    """A small Steam folder. Big enough to go wrong in every way we could think of."""
    def put(name, content=b"something " * 300, mode=0o644, no_cow=False):
        path = steam / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.touch()
        if no_cow:
            do("chattr", "+C", path)
        path.write_bytes(content)
        path.chmod(mode)
        return path

    put(f"{GAME}/Hibiki/Content/Paks/pak0.ucas", os.urandom(3 << 20))
    with put(f"{GAME}/reserved.bin").open("r+b") as file:  # Steam reserves room before it writes
        os.posix_fallocate(file.fileno(), 0, 1 << 20)
    with put(f"{GAME}/holes.bin").open("r+b") as file:
        file.truncate(50 << 20)
    put(os.fsdecode("steamapps/common/Hi-Fi RUSH/Musik für\nalle \udcff.txt".encode("utf-8", "surrogateescape")))
    put(f"{GAME}/tiny", b"x")
    put(f"{GAME}/nothing", b"")
    os.utime(put(f"{GAME}/old.txt"), ns=(981173106987654321, 981173106987654321))
    os.setxattr(put(f"{GAME}/noted.txt"), "user.note", b"kept")
    put(f"{GAME}/fixed.dat", os.urandom(300000), no_cow=True)      # not copied on writing, in a folder that is
    (steam / GAME / "fixed").mkdir()
    do("chattr", "+C", steam / GAME / "fixed")
    put(f"{GAME}/fixed/inside.dat", os.urandom(300000))            # takes after its folder
    put(f"{GAME}/fixed/deeper/inside.dat", os.urandom(300000))
    put(f"{TOOL}/files/bin/wine", mode=0o755)
    os.link(steam / TOOL / "files/bin/wine", steam / TOOL / "files/bin/wine64")
    os.link(steam / TOOL / "files/bin/wine", steam / "steamapps/common/a copy of wine")
    for name, target in (("bin/wineserver", "wine"), ("nowhere", "/not/there"), ("up", "../..")):
        os.symlink(target, steam / TOOL / "files" / name)
    os.symlink("Hi-Fi RUSH", steam / "steamapps/common/Another name")
    put(f"{TOOL}/files/locked/one.dll", mode=0o444)
    put(f"{TOOL}/files/locked/deeper/two.dll", mode=0o400)
    (steam / TOOL / "empty").mkdir()
    os.mkfifo(steam / TOOL / "pipe")
    put("steamapps/downloading/1817230/Hibiki/half.part", os.urandom(200000))
    put("steamapps/downloading/state_1817230_1817231.patch")
    (steam / "steamapps/temp").mkdir()
    put("steamapps/shadercache/1817230/fozpipelinesv6/steam_pipeline_cache.foz", os.urandom(200000))
    put(SAVE)
    os.symlink(steam, steam / "steamapps/compatdata/1817230/pfx/s:")
    put("steamapps/workshop/content/4000/1/add-on.gma")
    put("steamapps/appmanifest_1817230.acf")
    put("steamapps/libraryfolders.vdf")
    put("userdata/1/config/localconfig.vdf")
    put("config/loginusers.vdf")
    do("chown", "--recursive", "--no-dereference", f"{PERSON}:{PERSON}", steam)
    (steam / TOOL / "empty").chmod(0o2775)
    for name in ("files/locked/deeper", "files/locked"):
        (steam / TOOL / name).chmod(0o555)


def look(steam):
    """Everything in Steam's folder, the way Steam sees it: names, content, owner, rights, dates and the rest."""
    seen, first = {}, {}

    def walk(folder, inside):
        for entry in os.scandir(folder):
            name = f"{inside}{entry.name}"
            if name == "steamapps/common/.aquarius" or name.startswith("steamapps/.") and name.endswith(".aquarius"):
                continue
            info = os.stat(entry.path) if name in WORKING else os.lstat(entry.path)
            what = [stat.filemode(info.st_mode), info.st_uid, info.st_gid]
            if name not in ("steamapps", "steamapps/common"):
                what.append(info.st_mtime_ns)
            if stat.S_ISDIR(info.st_mode):
                walk(entry.path, name + "/")
            elif stat.S_ISLNK(info.st_mode):
                what.append(os.readlink(entry.path))
            else:
                # Two names of one file stay two names of one file.
                what += [info.st_size, info.st_nlink, first.setdefault((info.st_dev, info.st_ino), name)]
            if stat.S_ISREG(info.st_mode):
                with open(entry.path, "rb") as file:
                    what.append(hashlib.file_digest(file, "sha256").hexdigest())
                what += [(key, os.getxattr(entry.path, key)) for key in sorted(os.listxattr(entry.path))]
            if stat.S_ISREG(info.st_mode) or stat.S_ISDIR(info.st_mode):
                what.append(no_cow(entry.path))
            seen[name] = what

    # In a fixed order, so that `first` is the same each time.
    scandir = os.scandir
    os.scandir = lambda folder: sorted(scandir(folder), key=lambda entry: os.fsencode(entry.name))
    try:
        walk(steam, "")
    finally:
        os.scandir = scandir
    return seen


class Disk:
    """A btrfs disk in a file, mounted the way a Mac mounts its home folders."""

    def __init__(self, folder, name):
        self.file, self.place = folder / f"{name}.raw", folder / name
        self.place.mkdir()

    def make(self):
        with self.file.open("wb") as file:
            file.truncate(6 << 30)
        do("mkfs.btrfs", "-q", self.file)
        self.mount()
        do("btrfs", "subvolume", "create", self.place / "home")
        return self

    def mount(self):
        # Without discard: a copy of the file is what is on the disk at that moment.
        do("mount", "-o", "loop,compress=zstd:1,nodiscard", self.file, self.place)

    def unmount(self):
        do("umount", self.place)

    def used(self):
        do("sync", "--file-system", self.place)
        info = os.statvfs(self.place)
        return (info.f_blocks - info.f_bfree) * info.f_frsize

    @property
    def steam(self):
        return self.place / "home/Steam"


class Apart(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folder = pathlib.Path(tempfile.mkdtemp(prefix="games-apart-"))
        cls.folder.chmod(0o755)
        cls.program = cls.folder / "program"
        shutil.copy(PROGRAM, cls.program)
        cls.program.chmod(0o755)
        # One disk with a Steam folder, to start every test from.
        cls.fresh = Disk(cls.folder, "fresh").make()
        cls.fresh.steam.mkdir()
        pretend(cls.fresh.steam)
        cls.before = look(cls.fresh.steam)
        cls.fresh.unmount()

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.folder)

    def setUp(self):
        self.settings = self.folder / "settings"
        shutil.rmtree(self.settings, ignore_errors=True)
        self.settings.mkdir()
        os.chown(self.settings, PERSON, PERSON)
        self.disk = self.start_over("disk")

    def start_over(self, name, disk=None):
        """A disk as fresh as the first one, or a copy of the given one the way it is right now."""
        new = Disk.__new__(Disk)
        new.file, new.place = self.folder / f"{name}.raw", self.folder / name
        new.place.mkdir(exist_ok=True)
        do("cp", "--sparse=always", (disk or self.fresh).file, new.file)
        if disk is None:
            new.mount()
            self.addCleanup(lambda: os.path.ismount(new.place) and new.unmount())
        return new

    def start(self, *arguments, steam=None, **options):
        """Run the program as the person."""
        return subprocess.run([self.program, *arguments, steam or self.disk.steam], user=PERSON, group=PERSON, extra_groups=[],
                              env={"PATH": os.environ["PATH"], "XDG_CONFIG_HOME": str(self.settings), **options}, capture_output=True, text=True)

    def inside(self, change, apart_=True, steam=None):
        """The same in a program of its own whose insides `change` may alter first. Answers with its exit code."""
        child = os.fork()
        if not child:
            try:
                os.setgroups([])
                os.setgid(PERSON)
                os.setuid(PERSON)
                change()
                apart.arrange(steam or self.disk.steam, apart_, None)
                os._exit(0)
            except apart.Leave:
                os._exit(1)
            except BaseException:
                traceback.print_exc()
                os._exit(2)
        return os.waitstatus_to_exitcode(os.waitpid(child, 0)[1])

    def check_apart(self, steam):
        self.assertEqual((steam / "steamapps/common").stat().st_ino, 256)
        for name in WORKING:
            self.assertEqual(os.readlink(steam / name), f"common/.aquarius/{name.partition('/')[2]}")
        self.check_no_leftovers(steam)

    def check_ordinary(self, steam):
        for name in ("steamapps/common", *WORKING):
            self.assertFalse((steam / name).is_symlink())
            self.assertNotEqual((steam / name).stat().st_ino, 256)
        self.assertFalse((steam / "steamapps/common/.aquarius").exists())
        self.check_no_leftovers(steam)

    def check_no_leftovers(self, steam):
        self.assertEqual([name for name in os.listdir(steam / "steamapps") if name.endswith(".aquarius")], [])

    def check_same(self, steam, before=None):
        self.maxDiff = 3000
        self.assertEqual(look(steam), before or self.before)

    def test_everything_stays_as_steam_knows_it(self):
        untouched = {name: (self.disk.steam / name).stat().st_ino for name in (SAVE, "config", "userdata", "steamapps/workshop")}
        done = self.start()
        self.assertEqual((done.returncode, done.stdout, done.stderr), (0, "", ""))
        self.check_apart(self.disk.steam)
        self.check_same(self.disk.steam)
        self.assertEqual(untouched, {name: (self.disk.steam / name).stat().st_ino for name in untouched})

    def test_after_that_it_only_looks(self):
        self.start()
        # Without any other program to call, it could not do anything.
        done = subprocess.run([sys.executable, "-I", self.program, self.disk.steam], user=PERSON, group=PERSON, extra_groups=[],
                              env={"PATH": "/nowhere", "XDG_CONFIG_HOME": str(self.settings)}, capture_output=True, text=True)
        self.assertEqual((done.returncode, done.stderr), (0, ""))

    def test_it_takes_no_room(self):
        used = self.disk.used()
        self.start()
        self.assertLess(self.disk.used() - used, 2 << 20)

    def test_a_deleted_game_gives_its_room_back(self):
        game, home = self.disk.steam / GAME, self.disk.place / "home"
        big = self.disk.steam / "steamapps/common/Big/big.bin"

        def room_after_deleting(snapshot):
            big.parent.mkdir()
            big.write_bytes(os.urandom(64 << 20))
            os.chown(big.parent, PERSON, PERSON)
            os.chown(big, PERSON, PERSON)
            do("btrfs", "subvolume", "snapshot", "-r", home, self.disk.place / snapshot)
            used = self.disk.used()
            shutil.rmtree(big.parent)
            return used - self.disk.used()

        self.assertLess(room_after_deleting("today"), 8 << 20)
        self.assertEqual(self.start().returncode, 0)
        self.assertGreater(room_after_deleting("from now on"), 60 << 20)
        # What a person would miss is in the snapshot, and the games are not.
        kept = self.disk.place / "from now on/Steam"
        self.assertEqual((kept / SAVE).read_bytes(), (self.disk.steam / SAVE).read_bytes())
        for name in ("config/loginusers.vdf", "userdata/1/config/localconfig.vdf", "steamapps/appmanifest_1817230.acf"):
            self.assertTrue((kept / name).is_file(), name)
        self.assertEqual(os.listdir(kept / "steamapps/common"), [])
        self.assertTrue(game.is_dir())

    def test_the_power_goes_at_every_step(self):
        def go_at(step):
            """Every change on the disk is a step. At this one the program is gone, halfway if it takes long."""
            left = itertools.count(step, -1)

            def counted(function, halfway=lambda *_: None):
                def instead(*arguments, **options):
                    if next(left) == 1:
                        halfway(*arguments)
                        os._exit(CUT)
                    return function(*arguments, **options)
                return instead

            def halfway(*command):
                if command[0] == "cp":
                    run(*command[:7])
                elif command[0] == "rm":
                    for entry in list(command[-1].iterdir())[::2]:
                        run(*command[:-1], entry)

            run = apart.run
            apart.run = counted(run, halfway)
            apart.change_places = counted(apart.change_places)
            for name in ("mkdir", "symlink_to", "unlink"):
                setattr(pathlib.Path, name, counted(getattr(pathlib.Path, name)))

        for way, check in ((True, self.check_apart), (False, self.check_ordinary)):
            start = self.disk
            if not way:
                self.start()
                (self.settings / "aquarius").mkdir()
                (self.settings / "aquarius/games-in-snapshots").touch()
            do("sync", "--file-system", start.place)
            start.unmount()
            for step in itertools.count(1):
                with self.subTest(way="apart" if way else "back", step=step):
                    do("cp", "--sparse=always", start.file, self.folder / "start.raw")
                    now = Disk.__new__(Disk)
                    now.file, now.place = self.folder / "start.raw", start.place
                    now.mount()
                    try:
                        code = self.inside(lambda: go_at(step), way, now.steam)
                        self.assertIn(code, (0, CUT))
                        # What a disk has on it that lost its power right now.
                        do("cp", "--sparse=always", now.file, self.folder / "cut.raw")
                        # Whatever was going on, Steam finds everything at any moment.
                        self.check_same(now.steam)
                        self.assertEqual(self.start(steam=now.steam).stderr, "")
                        check(now.steam)
                        self.check_same(now.steam)
                    finally:
                        now.unmount()
                    now.file = self.folder / "cut.raw"
                    now.mount()
                    try:
                        self.check_same(now.steam)
                        self.assertEqual(self.start(steam=now.steam).stderr, "")
                        check(now.steam)
                        self.check_same(now.steam)
                    finally:
                        now.unmount()
                if code == 0:
                    break
            print(f"    {step - 1} steps", "apart" if way else "back", file=sys.stderr)
            self.assertGreater(step, 15)
            start.mount()

    def test_the_very_first_start(self):
        steam = self.disk.place / "home/New"
        steam.mkdir()
        os.chown(steam, PERSON, PERSON)
        self.assertEqual(self.start(steam=steam).stderr, "")
        self.check_apart(steam)
        self.assertEqual({name: os.listdir(steam / name) for name in WORKING}, dict.fromkeys(WORKING, []))
        self.assertEqual({(steam / name).stat().st_uid for name in ("steamapps", "steamapps/common", *WORKING)}, {PERSON})

    def test_steam_is_not_there(self):
        done = self.start(steam=self.disk.place / "home/nothing")
        self.assertEqual((done.returncode, done.stdout), (0, ""))
        self.assertFalse((self.disk.place / "home/nothing").exists())

    def test_a_working_folder_appears_later(self):
        shutil.rmtree(self.disk.steam / "steamapps/shadercache")
        self.start()
        self.check_apart(self.disk.steam)
        # Somebody deletes a link, and Steam makes a folder of it.
        folder = self.disk.steam / "steamapps/shadercache"
        folder.unlink()
        folder.mkdir()
        (folder / "new").write_text("new")
        subprocess.run(["chown", "-R", f"{PERSON}:{PERSON}", folder], check=True)
        self.assertEqual(self.start().stderr, "")
        self.check_apart(self.disk.steam)
        self.assertEqual((folder / "new").read_text(), "new")

    def test_somebody_deletes_the_games_folder(self):
        for way in ("--on", "--off"):
            with self.subTest(way=way):
                self.start("--on")
                shutil.rmtree(self.disk.steam / "steamapps/common")
                (self.disk.steam / "steamapps/common").mkdir()  # and Steam makes a new one
                os.chown(self.disk.steam / "steamapps/common", PERSON, PERSON)
                self.assertEqual(self.start(way).stderr, "")
                (self.check_apart if way == "--on" else self.check_ordinary)(self.disk.steam)

    def test_off_stays_off_until_on(self):
        self.start()
        done = self.start("--off")
        self.assertEqual((done.returncode, done.stdout), (0, "Done. Steam's games are part of the snapshots again.\n"))
        for _ in range(2):
            self.check_ordinary(self.disk.steam)
            self.check_same(self.disk.steam)
            self.assertEqual(self.start().returncode, 0)
        done = self.start("--on")
        self.assertEqual((done.returncode, done.stdout), (0, "Done. Steam's games are left out of the snapshots.\n"))
        self.check_apart(self.disk.steam)
        self.check_same(self.disk.steam)

    def test_nothing_happens_while_a_game_runs(self):
        program = self.disk.steam / TOOL / "sleep"
        shutil.copy(shutil.which("sleep"), program)
        os.chown(program, PERSON, PERSON)
        before = look(self.disk.steam)
        save = (self.disk.steam / SAVE).open()
        self.addCleanup(save.close)
        for way, command, options in (("it works in there", "sleep", {"cwd": self.disk.steam / GAME}),
                                      ("it is a program from there", program, {}),
                                      ("it has a file open", "sleep", {"stdin": save})):
            with self.subTest(way):
                game = subprocess.Popen([command, "60"], user=PERSON, group=PERSON, extra_groups=[], **options)
                try:
                    time.sleep(0.2)
                    done = self.start()
                    self.assertEqual(done.returncode, 1)
                    self.assertIn("Steam or a game is running", done.stderr)
                    self.check_ordinary(self.disk.steam)
                    self.check_same(self.disk.steam, before)
                finally:
                    game.kill()
                    game.wait()
        save.close()
        self.assertEqual(self.start().stderr, "")
        self.check_apart(self.disk.steam)

    def test_the_lock_that_steam_holds(self):
        # Aurora's proton-env takes the lock, then comes our line in /usr/bin/steam.
        lock = self.settings / "lease"
        home = self.disk.place / "home/person"
        (home / ".steam").mkdir(parents=True)
        (home / ".steam/root").symlink_to(self.disk.steam)
        script = ('exec {aurora_proton_lease}>>"$1"; flock -s "$aurora_proton_lease"\n'
                  + OUR_LINE.replace("/usr/libexec/aquarius-mac-games-apart", '"$2"')
                  + '\nflock -n "$1" true || echo "still held"\n')

        def steam():
            return subprocess.run(["bash", "--norc", "-euo", "pipefail", "-c", script, "steam", lock, self.program], user=PERSON, group=PERSON,
                                  extra_groups=[], env={"PATH": os.environ["PATH"], "HOME": str(home), "XDG_CONFIG_HOME": str(self.settings)},
                                  check=True, capture_output=True, text=True)

        with lock.open("a") as other:
            os.chown(lock, PERSON, PERSON)
            fcntl.flock(other, fcntl.LOCK_SH)  # another game
            done = steam()
            self.assertEqual(done.stdout, "still held\n")
            self.assertIn("Steam or a game is running", done.stderr)
            self.check_ordinary(self.disk.steam)
        done = steam()
        self.assertEqual((done.stdout, done.stderr), ("still held\n", ""))
        self.check_apart(self.disk.steam)
        self.check_same(self.disk.steam)

    def test_two_starts_at_once(self):
        runs = [subprocess.Popen([self.program, self.disk.steam], user=PERSON, group=PERSON, extra_groups=[],
                                 env={"PATH": os.environ["PATH"], "XDG_CONFIG_HOME": str(self.settings)}) for _ in range(4)]
        for one in runs:
            one.wait()
        self.start()
        self.check_apart(self.disk.steam)
        self.check_same(self.disk.steam)

    def test_something_changes_while_it_copies(self):
        save_as = {"the game": f"{GAME}/tiny", "a download": "steamapps/downloading/state_1817230_1817231.patch"}
        for what, name in save_as.items():
            for way in (True, False):
                with self.subTest(what, way=way):
                    self.start("--on" if not way else "--off")
                    before = look(self.disk.steam)

                    def change():
                        run, times = apart.run, itertools.count()

                        def instead(*command):
                            run(*command)
                            if command[0] == "sync" and not next(times):  # everything is copied by now
                                (self.disk.steam / name).write_bytes(b"new, and just as important")
                        apart.run = instead

                    self.assertEqual(self.inside(change, way), 1)
                    (self.check_ordinary if way else self.check_apart)(self.disk.steam)
                    self.assertEqual((self.disk.steam / name).read_bytes(), b"new, and just as important")
                    after = look(self.disk.steam)
                    self.assertEqual({k for k in after if after[k] != before.get(k)}, {name})
                    self.assertEqual(after.keys(), before.keys())

    def test_a_copy_with_a_mistake_is_not_used(self):
        def spoil(how):
            run = apart.run

            def instead(*command):
                run(*command)
                if command[0] == "cp":
                    how(next(path for path in pathlib.Path(command[4]).rglob("*") if path.is_file() and path.stat().st_size))
            apart.run = instead

        for how in (pathlib.Path.unlink, lambda path: path.chmod(0o777), lambda path: os.truncate(path, 0)):
            self.assertEqual(self.inside(lambda: spoil(how)), 1)
            self.check_ordinary(self.disk.steam)
            self.check_same(self.disk.steam)

    def test_an_almost_full_disk(self):
        def full():
            apart.ROOM = 100 << 30
        self.assertEqual(self.inside(full), 1)
        self.check_ordinary(self.disk.steam)
        self.check_same(self.disk.steam)

    def test_what_somebody_arranged_themselves_stays(self):
        elsewhere = self.disk.place / "home/elsewhere"
        elsewhere.mkdir()
        # One working folder, on another disk for example.
        shutil.rmtree(self.disk.steam / "steamapps/shadercache")
        (self.disk.steam / "steamapps/shadercache").symlink_to(elsewhere)
        self.assertEqual(self.start().stderr, "")
        self.assertEqual(os.readlink(self.disk.steam / "steamapps/shadercache"), str(elsewhere))
        self.assertEqual((self.disk.steam / "steamapps/common").stat().st_ino, 256)
        # All of it.
        for number, name in enumerate(("steamapps", "steamapps/common")):
            steam = self.disk.place / f"home/{number}"
            (steam / name).parent.mkdir(parents=True)
            (steam / name).symlink_to(elsewhere)
            do("chown", "-Rh", f"{PERSON}:{PERSON}", steam)
            self.assertIn("another part of the disk", self.start(steam=steam).stderr)
            self.assertEqual((os.readlink(steam / name), os.listdir(elsewhere)), (str(elsewhere), []))
        steam = self.disk.place / "home/own"
        steam.mkdir()
        do("btrfs", "subvolume", "create", steam / "steamapps")
        (steam / "steamapps/common").mkdir()
        do("chown", "-R", f"{PERSON}:{PERSON}", steam)
        self.assertIn("another part of the disk", self.start(steam=steam).stderr)
        self.assertEqual(os.listdir(steam / "steamapps"), ["common"])
        # Something of somebody else's with the name that we use.
        strange = self.disk.steam / "steamapps/.temp.aquarius"
        (self.disk.steam / "steamapps/temp").unlink()
        (self.disk.steam / "steamapps/temp").mkdir()
        strange.mkdir()
        (strange / "mine").touch()
        self.assertIn("is not something this program leaves behind", self.start().stderr)
        self.assertTrue((strange / "mine").exists())

    def test_a_disk_without_snapshots(self):
        with tempfile.TemporaryDirectory(dir="/dev/shm") as folder:
            os.chmod(folder, 0o755)
            steam = pathlib.Path(folder) / "Steam"
            (steam / "steamapps/common/Game").mkdir(parents=True)
            do("chown", "-R", f"{PERSON}:{PERSON}", steam)
            self.assertIn("this disk has no snapshots", self.start(steam=steam).stderr)
            self.assertEqual(os.listdir(steam / "steamapps"), ["common"])


if __name__ == "__main__":
    if os.geteuid():
        sys.exit("Run it with sudo: it mounts a disk that is in a file.")
    # A mount namespace of its own, so nothing stays mounted when this is stopped.
    if not os.environ.get("AQ_OWN_MOUNTS"):
        os.execvpe("unshare", ["unshare", "--mount", "--propagation", "private", sys.executable, *sys.argv], {**os.environ, "AQ_OWN_MOUNTS": "1"})
    ctypes.CDLL(None).umask(0o022)
    unittest.main()
