#!/usr/bin/python3
"""What takes the room on a Mac with MiracleOS? This only looks. It changes nothing.

    sudo python3 -I neo-room.py

btrfs squeezes files, so the size a file shows is not the room it takes. This asks
btrfs itself, the way compsize does, and counts shared room only once.
"""
import fcntl
import json
import os
import re
import struct
import subprocess
import sys

DISK, HOME = sys.argv[1:3] if len(sys.argv) == 3 else ("/sysroot", "/var/home")
VAR = f"{DISK}/ostree/deploy/default/var"
GB = 1e9
BIG = 0.3 * GB          # smaller folders are only added up
ONE_THING = ("common", "compatdata", "shadercache", "downloading", "app", "runtime")

TREE_SEARCH_V2 = 0xC0709411
KEY = struct.Struct("<7Q4I4QQ")
HEAD = struct.Struct("<QQQII")
EXTENT = struct.Struct("<QQBBHB")
PLACE = struct.Struct("<QQ")
ROOM = 65536
MAX = 2**64 - 1

counted = set()         # parts of the disk that are counted already
hardlinks = set()


def takes(path, inode):
    """The room a file takes on the disk, and its size unpacked."""
    disk = plain = offset = 0
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    except OSError:
        return 0, 0
    try:
        while True:
            buffer = bytearray(KEY.size + ROOM)
            KEY.pack_into(buffer, 0, 0, inode, inode, offset, MAX, 0, MAX, 108, 108, 2**32 - 1, 0, 0, 0, 0, 0, ROOM)
            fcntl.ioctl(fd, TREE_SEARCH_V2, buffer)
            items = struct.unpack_from("<I", buffer, 64)[0]
            if items == 0:
                return disk, plain
            at = KEY.size
            for _ in range(items):
                _, _, offset, _, length = HEAD.unpack_from(buffer, at)
                at += HEAD.size
                _, unpacked, _, _, _, kind = EXTENT.unpack_from(buffer, at)
                if kind == 0:                       # so small that it sits in btrfs's lists
                    disk += length - EXTENT.size
                    plain += unpacked
                else:
                    place, size = PLACE.unpack_from(buffer, at + EXTENT.size)
                    if place and place not in counted:
                        counted.add(place)
                        disk += size
                        plain += unpacked
                at += length
            offset += 1
    except OSError:
        return disk, plain
    finally:
        os.close(fd)


class Folder:
    def __init__(self, name):
        self.name, self.disk, self.plain, self.new, self.inside = name, 0, 0, 0, []


def look(path, newer_than=None, skip=()):
    """Adds up a folder. Stays on its part of the disk."""
    folder = Folder(os.path.basename(path))
    try:
        here = os.lstat(path).st_dev
        entries = list(os.scandir(path))
    except OSError:
        return folder
    for entry in entries:
        try:
            about = entry.stat(follow_symlinks=False)
        except OSError:
            continue
        if entry.path in skip:
            continue
        if entry.is_dir(follow_symlinks=False):
            if about.st_dev != here:
                continue
            child = look(entry.path, newer_than, skip)
            folder.inside.append(child)
            disk, plain, new = child.disk, child.plain, child.new
        elif entry.is_file(follow_symlinks=False):
            if about.st_nlink > 1:
                if (about.st_dev, about.st_ino) in hardlinks:
                    continue
                hardlinks.add((about.st_dev, about.st_ino))
            disk, plain = takes(entry.path, about.st_ino)
            new = disk if newer_than is not None and about.st_ino > newer_than else 0
        else:
            continue
        folder.disk += disk
        folder.plain += plain
        folder.new += new
    return folder


def biggest(folder, path="", depth=0):
    """The folders worth naming: as deep as it helps, but a game is one thing."""
    found = []
    for child in folder.inside:
        if child.disk < BIG:
            continue
        where = f"{path}/{child.name}".lstrip("/")
        deeper = biggest(child, where, depth + 1) if depth < 6 and folder.name not in ONE_THING else []
        if sum(size for size, _ in deeper) >= 0.6 * child.disk:
            found += deeper
        else:
            found.append((child.disk, where))
    return sorted(found, reverse=True)


def ask(*command):
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=120).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def line(what, size, more=""):
    print(f"{what:<48}{size / GB:6.1f} GB" + (f"  {more}" if more else ""))


def folders(folder, most):
    named = biggest(folder)[:most]
    for room, where in named:
        line("  " + (where if len(where) <= 45 else "…" + where[-44:]), room)
    if named:
        line("  all the rest in it", folder.disk - sum(room for room, _ in named))


if os.geteuid() != 0:
    sys.exit("This needs sudo.")
print("Looking. This can take a minute.\n", flush=True)

about = os.statvfs(DISK)
size, free = about.f_blocks * about.f_frsize, about.f_bavail * about.f_frsize
used = (about.f_blocks - about.f_bfree) * about.f_frsize
line("THE DISK", size, f"{used / GB:.1f} used, {free / GB:.1f} free")

try:
    with open(f"{VAR}/lib/aquarius/mac-tidy", encoding="ascii") as file:
        reached = int(file.read())
except (OSError, ValueError):
    reached = 0
status = ask("ostree", "admin", "status")
versions = len(re.findall(r"^[* ] *\S+ [0-9a-f]{64}\.\d+", status, re.M))
systems = look(f"{DISK}/ostree/repo", reached)
own = look(f"{DISK}/ostree", None, (f"{DISK}/ostree/repo", VAR))
line(f"MIRACLEOS, {versions} versions", systems.disk + own.disk, f"{systems.new / GB:.1f} not squeezed yet")
try:
    state = json.loads(ask("bootc", "status", "--format=json"))["status"]
    for slot in ("staged", "booted", "rollback"):
        if state.get(slot):
            image = state[slot].get("image") or {}
            print(f"  {slot:<9}{image.get('imageDigest', '?')[7:19]}  {(image.get('timestamp') or '')[:16]}")
except (ValueError, KeyError, TypeError):
    pass

apps = look(f"{VAR}/lib/flatpak", reached)
line("APPS", apps.disk, f"{apps.new / GB:.1f} not squeezed yet")

people = look(HOME)
line("HOME FOLDER", people.disk)
folders(people, 10)

rest = look(VAR, None, (f"{VAR}/lib/flatpak", f"{VAR}/home"))
line("LOGS, CACHES AND THE LIKE", rest.disk)
folders(rest, 4)

left = look(DISK, None, (f"{DISK}/ostree",))
line("LEFT FROM FEDORA", left.disk, " ".join(sorted(child.name for child in left.inside if child.disk > 1e6)))

lists = {}
for row in ask("btrfs", "filesystem", "usage", "-b", DISK).splitlines():
    for kind in ("Data", "Metadata"):
        if row.startswith(f"{kind},"):
            times = 2 if ",DUP" in row else 1
            lists[kind] = [int(number) * times for number in re.findall(r"(?:Size|Used):(\d+)", row)]
reserved, in_use = lists.get("Metadata", [0, 0])
line("THE DISK'S OWN LISTS", in_use, f"{reserved / GB:.1f} set aside")
parts = [row.split(" path ", 1)[-1] for row in ask("btrfs", "subvolume", "list", DISK).splitlines()]
line("NOT EXPLAINED", used - in_use - sum(f.disk for f in (systems, own, apps, people, rest, left)), " ".join(parts)[:60])

print(f"\nCleanup by hand: {'done' if reached else 'NOT DONE'}. By itself:")
rows = [row for row in ask("journalctl", "-u", "aquarius-mac-tidy.service", "--no-pager", "-o", "short").splitlines()
        if "GB are free." in row and "This makes" not in row or "are free now" in row or "STOPPED" in row or "ailed" in row]
for row in rows[-4:] or ["not yet"]:
    print("  " + (row[:12] + "  " + row.split("]: ", 1)[-1][:62] if "]: " in row else row))
print(f"\n(For Claude: {systems.disk / GB:.2f} {systems.plain / GB:.2f} {own.disk / GB:.2f} {apps.disk / GB:.2f} {apps.plain / GB:.2f} {reached} {status.count('Pinned: yes')} {' '.join(f'{number / GB:.1f}' for number in lists.get('Data', []))})")
