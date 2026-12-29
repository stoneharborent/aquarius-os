# Snapshots — getting back a file you deleted or saved over

*Written 2026-12-18, when Royce approved the feature (it was FEATURES 014's
deferred "home snapshots"). Assumes you have never used Linux.*

---

## The one-paragraph version

Every hour, AquariusOS quietly takes a **snapshot** of your home folder: a
frozen, read-only picture of every file in it at that moment. If you delete a
file, or save over it by mistake, the version from an hour ago — or yesterday,
or a few weeks ago — is still inside a snapshot, and you can copy it back. It
is the same idea as Time Machine on the Mac, and you do not have to do anything
to switch it on.

**⚠️ A snapshot is NOT a backup.** It lives on the **same disk** as your files.
If that disk dies, is stolen, or the computer is dropped, the snapshots go with
it. Snapshots protect you from **mistakes**. Only a copy on **another drive**
protects you from **losing the disk**. Keep doing both.

---

## What a snapshot is (and is not)

- **It is instant and nearly free.** AquariusOS installs onto a disk format
  called **btrfs**, which can take a snapshot in a fraction of a second. A
  snapshot does not copy your files: it just remembers them. It only starts to
  take up space when a file **changes or is deleted** afterwards, because then
  the old version has to be kept somewhere.
- **It is read-only.** Nothing — not you, not an app, not a virus running as
  you — can change what is inside a snapshot. You can only copy things out.
- **It covers your files, not the operating system.** The operating system
  already has its own undo: every update keeps the previous version on the
  disk, and you can boot back into it (see [`updater.md`](updater.md)). So
  snapshots are only of **/var/home**, which is where every account's home
  folder really lives (`/home` is a signpost to it).
- **It is not a backup** — see the warning above. Same disk.

---

## How many are kept

| Kind | Kept | So you can go back… |
| --- | --- | --- |
| Hourly | the last **12** | to any hour in the last half day |
| Daily | the last **7** | to any day in the last week |
| Weekly | the last **4** | to any week in the last month |
| Monthly | the last **3** | to any month in the last quarter |
| Yearly | none | — |
| Taken by hand (`aq snapshot now`) | the newest **10** | to just before something you were nervous about |

**When the disk gets full, older ones go early.** If free space on the disk
drops below **20%**, the hourly clean-up deletes the oldest snapshots until
there is room again — but always keeps at least the last 4 hourly and 3 daily
ones, so the recent past is never lost to make room.

These numbers are a starting point Royce can change. They live in one list at
the top of `/usr/libexec/aquarius-snapshots` (`AQS_SETTINGS`), and a machine
picks them up when its snapshots are first set up. To change them on a machine
that is already running, see [Changing how many are kept](#changing-how-many-are-kept).

---

## Getting a file back

### Without a terminal (Files)

1. Open **Files**.
2. Press **Ctrl+L** (a box for typing a location appears at the top).
3. Type `/var/home/.snapshots` and press **Enter**.
4. You see numbered folders. **Each number is one snapshot**; higher numbers
   are newer. To see *when* each one was taken, switch to the list view (the
   button with lines on it, top right) and look at **Modified** — or type
   `aq snapshot list` in a terminal.
5. Open a number, then **snapshot**, then **your name**. That is your home
   folder exactly as it was at that moment.
6. Find the file. **Right-click → Copy**, go back to where it belongs, and
   **Paste**. (You cannot drag it *out* by moving it — snapshots are read-only
   — but copying always works.)

Tip: after step 3, press **Ctrl+D** to bookmark `/var/home/.snapshots` in the
sidebar, so next time it is one click.

### With a terminal (`aq`)

```
aq snapshot restore ~/Documents/script.docx
```

That is the whole thing. It finds the **most recent snapshot whose copy is
different from the file you have now**, and copies it back **beside** the
original:

```
~/Documents/script (restored from 2026-12-18 14.00).docx
```

- **Nothing is ever overwritten.** Your current file is not touched, and if
  that "restored" name already exists you get `… 14.00 2).docx` instead.
- **Why "different from what you have now":** if you saved over a file at
  3 pm and it is now 5 pm, the 4 pm snapshot already has the *bad* version.
  Skipping copies identical to the current file means you get the version from
  before the bad save.
- **A deleted file** works the same way — you get the newest copy there is.
- **A whole folder** works too: `aq snapshot restore ~/Projects/Wedding`.

To choose a particular version yourself:

```
aq snapshot list ~/Documents/script.docx
```

shows every snapshot that has that file, with its size and when it was last
changed in each one. Then:

```
aq snapshot restore ~/Documents/script.docx --from 42
```

### Taking a snapshot right now

Before something risky — reorganising a project, running a script you found
online — take one by hand:

```
aq snapshot now "before reorganising the wedding project"
```

---

## Adding a project folder

Your home folder is covered automatically. A folder **somewhere else** — on a
second drive inside the computer, say — can be added:

```
aq snapshot add /run/media/royce/Projects
```

What happens depends on the drive, and `aq` tells you which in plain English
**before asking for any password**:

- **It is a btrfs "subvolume"** — it asks for your password once and sets it
  up, with the same "how many are kept" as your home folder. Its snapshots are
  in `<that folder>/.snapshots/`.
- **It is on btrfs, but an ordinary folder** — btrfs can only snapshot a whole
  *subvolume* (think: a folder btrfs has been told to treat as its own little
  disk). `aq` prints the exact steps to turn the folder into one, and **does
  nothing itself**, because doing it means moving every file in the folder.
  The steps rename the old folder out of the way, make a new subvolume, copy
  everything across (instantly — btrfs shares the data instead of duplicating
  it), and only then delete the old copy. **Read all of the steps before
  starting.** The last one is permanent.
- **It is not btrfs at all** — exFAT, NTFS, ext4, a Mac drive. Snapshots are a
  feature of btrfs itself, so they are not possible there without erasing the
  drive. Back it up instead: copy it to another drive regularly, or use the
  **Backups** app (Déjà Dup, from Flathub).

To stop snapshotting a project folder:

```
aq snapshot remove /run/media/royce/Projects
```

⚠️ That **deletes the folder's snapshots** (it asks you to type `yes` first).
The folder and the files in it are not touched. If you only want to stop *new*
snapshots, use `aq snapshot off /run/media/royce/Projects` instead.

---

## How much space it uses

A snapshot costs **only what has changed since it was taken.** Day to day that
is small. The case to understand is **deleting something big**:

> You finish a project and delete 200 GB of footage. The disk does **not** get
> 200 GB back straight away, because the snapshots from before you deleted it
> still hold it. It comes back as those snapshots age out — or sooner if the
> disk drops below 20% free, when the clean-up deletes older snapshots early.

To get the space back **now**:

```
aq snapshot list                 # see the numbers
aq snapshot delete 12-40         # delete snapshots 12 to 40
```

`aq snapshot status` shows how much space is free on the disk.

### Folders you might not want snapshotted

btrfs cannot leave out a folder from a snapshot — **with one exception: a
folder that is its own subvolume is skipped.** On a Mac, MiracleOS does this for
your [Steam games](#steam-games-on-a-mac). Nothing else is done for you. The ones
worth knowing about:

- **`~/.cache`** — throw-away files apps keep for speed. Harmless to snapshot,
  but it churns.
- **`~/.local/share/Steam`** (on a PC) — games are huge and every update
  rewrites gigabytes, which the snapshots then hold on to for days.
- **`~/.local/share/containers`** — where DaVinci Resolve's environment lives.
- **Render caches and proxies** from video editors.

If one of these is eating space, it can be turned into its own subvolume with
the same steps `aq snapshot add` prints (`aq snapshot explain ~/.local/share/Steam`
shows them for that folder). It is then left out of every home snapshot.

### Steam games on a Mac

On a Mac, the games you install in Steam are left out of the snapshots (Royce,
2026-12-27). When you delete one, its room is free at once. A game can't be
rescued from a snapshot, but Steam can always download it again.

- **Still in the snapshots:** your saved games, sign-ins, settings, and add-ons
  from the Steam Workshop.
- **The exception:** a few games, mostly older ones, save into their own folder
  (`steamapps/common/…`). Those saves are left out together with the game.
- **It happens by itself** when you open Steam. The first time takes a few
  seconds. Your games stay installed, and nothing is downloaded again.
- **Snapshots from before that** still hold the games you had then. If you delete
  one of those games, its room comes back when these snapshots age out, after
  three months at the latest, or when less than 20% of the disk is free. To get
  it back now, delete them as shown [above](#how-much-space-it-uses).

`aq snapshot status` has a line that says so.

If you want games in the snapshots after all, close Steam and type:

```
/usr/libexec/aquarius-mac-games-apart --off
```

It stays that way until you type the same with `--on`.

### Miracle Drive

The folder of your [Miracle Drive](drive.md) is left out as well. You can let folders leave
this computer to make room, and with snapshots that room would only be free again months
later.

What is deleted in it goes to the Trash. Your Drive also keeps every earlier version of a
file, but Files has no button yet for getting one back.

If the folder was there before Miracle Drive, or lies on another drive, it stays as it is.

---

## Turning it off

```
aq snapshot off
```

asks for your password, and stops the **hourly** snapshots of your home folder.
The ones already taken are kept until they age out (delete them with
`aq snapshot delete` if you want the space now), and `aq snapshot now` still
works. It stays off after restarts and updates.

To switch it back on: `aq snapshot on`.

<details>
<summary>The deeper off switch, for completeness</summary>

The boot-time service that sets snapshots up is switched on from the read-only
part of the system, so `systemctl disable` does not stop it (the reason is in
`build_files/aq-lib.sh`). If you have deleted the home folder's snapshot
settings by hand on purpose and do not want them made again at the next boot:

```
sudo systemctl mask aquarius-snapshots-setup.service
```

</details>

---

## When your home folder cannot be snapshotted

`aq snapshot status` may say **"NOT snapshotted"** with one of these reasons:

- **"…on btrfs but is an ordinary folder, not its own subvolume"** — whether
  `/var/home` is its own subvolume was decided when AquariusOS was installed.
  The normal installer (the USB stick) makes it one. Some other ways of
  installing do not. AquariusOS **never** converts it for you, because that
  means moving every file of every account. Your choices:
  1. **Leave it**, and keep backups on another drive. Nothing is broken.
  2. **Convert it, with help.** It is the same four steps as for a project
     folder, but for the whole of `/var/home`, and it must be done from a text
     console (Ctrl+Alt+F3) with nobody logged into the desktop. Do this with
     Claude watching, not alone — it has not been rehearsed on the bench yet.
- **"…not on btrfs"** — this machine was installed onto a different disk
  format. Snapshots are not possible; use backups.

---

## Bench check for Royce

Do these on the bench PC after the update that brings this feature:

1. **Before anything else:** open a terminal and run `aq snapshot status`.
   The top line answers the big unknown — **is `/var/home` its own
   subvolume?** If it says **ON**, carry on. If it says **NOT snapshotted**,
   stop here and paste the whole output back; nothing else on this list will
   work, and that is expected.
2. `systemctl list-timers 'snapper*'` — two lines, **snapper-timeline** and
   **snapper-cleanup**, each with a "next" time.
3. Make a test file, snapshot, delete, restore:
   ```
   echo hello > ~/snapshot-test.txt
   aq snapshot now "bench test"
   rm ~/snapshot-test.txt
   aq snapshot restore ~/snapshot-test.txt
   ```
   A file called **`snapshot-test (restored from …).txt`** should appear in
   your home folder, containing `hello`.
4. In **Files**, Ctrl+L → `/var/home/.snapshots` → open the newest number →
   **snapshot** → your name. You should see your home folder, with no
   "permission denied".
5. `aq snapshot off` — a password box should say **"Change which folders get
   automatic snapshots"**. Then `aq snapshot status` says **OFF**. Then
   `aq snapshot on`.
6. An hour or two later: `aq snapshot list` shows snapshots described as
   **timeline**, one per hour.

---

## When it goes wrong

### `aq snapshot status` says "FAILED at the last boot"

The reason is on the next line. The full story is in the log:

```
journalctl -b -u aquarius-snapshots-setup.service
```

The most likely cause is a folder called `.snapshots` already in `/var/home`
from something else; snapper refuses to set up over it, and AquariusOS will not
delete it for you.

### "is not inside any folder that is being snapshotted", or "permission denied"

Listing and restoring without a password works for **administrators** (members
of the group called `wheel`). Run `groups` — if `wheel` is not in the answer,
this account is not an administrator, and an administrator has to restore files
for it.

### Files says it cannot open `/var/home/.snapshots`

snapper gives administrators access to that folder with an "ACL" (an extra
permission). Check it with `getfacl /var/home/.snapshots` — there should be a
line `group:wheel:r-x`. If not, this asks snapper to write it again:

```
sudo snapper -c home set-config ALLOW_GROUPS=wheel SYNC_ACL=yes
```

### "No snapshot has a different copy of …"

Every snapshot that has the file has exactly the copy you have now. Either the
file changed and changed back, or the version you want is older than the oldest
snapshot. `aq snapshot list FILE` shows exactly what there is.

### The disk is filling up

See [How much space it uses](#how-much-space-it-uses): `aq snapshot list`,
then `aq snapshot delete FIRST-LAST`.

### Changing how many are kept

On one machine, without waiting for an image change:

```
sudo snapper -c home set-config TIMELINE_LIMIT_HOURLY=4-24
```

(any of the settings listed by `/usr/libexec/aquarius-snapshots settings`).
To change the default for every machine, edit `AQS_SETTINGS` at the top of
`/usr/libexec/aquarius-snapshots` in the repo; it applies when a machine first
sets snapshots up.

---

## What is checked before an image is published

`build_files/85-snapshots.sh` fails the build unless: snapper is installed and
speaks the machine-readable options `aq` reads; its hourly and clean-up timers
are switched on **from /usr**; our program, its boot-time service and the
service's switched-on link are all present; the retention settings say what
this page says; the password box has its own wording; `aq snapshot` is wired
in; **no snapper settings for any one machine — above all none for the
operating system itself — are baked into the image**; and
`tests/test-snapshots.sh` passes against the copy in the image. That test
proves, against a fake snapper, that restore never overwrites, picks the
version from before a bad save, and that the boot-time setup never touches a
home folder it cannot snapshot.
