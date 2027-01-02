# Miracle Drive

Started 2026-12-29. So far only the Mac image's test version is meant to get it.

## The short version

- Miracle Drive is your own cloud. Your files live on your own computer at home, and a
  folder on every device is kept in step with it.
- You use it in **Files**, where it has a part of its own on the left, and in
  **Settings**, on the page "Miracle Drive". What you can do there is in Files' own guide,
  `docs/files.md` in the repository
  [aquarius-shell](https://github.com/stoneharborent/aquarius-shell).
- Once you have signed in, it starts by itself with the desktop. For somebody who has no
  Drive, nothing runs.

## Your files

- They are ordinary files, in the folder **Miracle Drive** in your home folder. So every
  app can use them, and they are there without the network, too.
- You choose which folders lie on this computer. The rest is only in your Drive.
- **What no computer keeps exists only once,** on the computer at home that your Drive
  runs on. That computer needs a second copy of its files on another disk.
- What is deleted, here or on another device, goes to the Trash of this computer.
- **If a disk has errors,** Miracle Drive says so once. Files that such a disk hides don't
  count as deleted, so your other devices keep them.
- **On a drive that a Mac or Windows uses, too,** "Audio" and "audio" are one folder. So if
  "Audio" is here, and your phone makes an "audio", that one is called "audio 2" from then
  on, on every device.
- The folder is not in the hourly snapshots. Why:
  [Miracle Drive in the snapshots guide](snapshots.md#miracle-drive).

## When it runs

| Where you are | What it does |
|---|---|
| On the desktop, MiracleOS or GNOME | It runs, if you have signed in. |
| In Game Mode | It rests, so the game has the network to itself. Afterwards it catches up. |
| Away from your Drive | Files says "Offline". Go on working: your changes are sent when it can be reached again. |
| Back on an older MiracleOS that doesn't have it | Your files stay in their folder, and nothing comes or goes. |

It only speaks up when you have to know something, for example when the disk is full, or
when a file was changed on two devices at once and it kept both.

## Looking at it in a terminal

You never have to. This says how things stand:

```
aquarius-sync status
```

And this what it has done since the computer was started:

```
journalctl --user -u aquarius-sync -b
```

## Turning it off

- **Sign out** in Settings, on the page "Miracle Drive". What is on this computer stays.
- **Only until you log in again:** `systemctl --user stop aquarius-sync`
- **For good, but still signed in:** `systemctl --user mask aquarius-sync`. The same with
  `unmask` takes that back.

## For whoever works on this next

- `drive_files/` holds the program. It comes ready-made from a private repository, see
  the README there.
- `build_files/83-miracle-drive.sh` puts it into the image, with the Node that runs it.
  Nothing in that step is about Macs, so a PC image only has to have the MiracleOS
  desktop first.
- `tests/test-miracle-drive.sh` signs in to a pretend Drive (`tests/pretend-drive.py`)
  and syncs with it, in the image. `tests/rehearse-mac-switch.sh` does it in a virtual
  computer: Game Mode, the snapshots, the folder's security label, and going back.
- The folder is a btrfs subvolume, a part of the disk by itself. The program makes it that
  way when the folder is new.
- It knows Game Mode by the name of its unit, `gamescope-session-plus@…`. If that name
  ever changes, `aquarius-sync.service` has to change with it. Step 83 looks after that.
- A PC with the first Drive app for Linux has units of its own in
  `~/.config/systemd/user`. Those win over the system's until they are removed.
