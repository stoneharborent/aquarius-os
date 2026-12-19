# Moving AquariusOS to Fedora 45 and GNOME 51

*Step by step, no Linux experience assumed. Nothing here erases your files, and
every step can be undone. Written 2026-12-17.*

## Where things stand

- The `fedora-45` branch builds all three images on Fedora 45 with GNOME 51 and
  publishes them under one test tag, `:45-testing`. Your normal images
  (`:latest`) are still Fedora 44, built from `main`.
- Everything `main` gained up to 2026-12-16 is on `fedora-45` too: links in
  apps (xdg-utils), Quick Look (Sushi), and following the newest NVIDIA driver.
- Fedora 45 **fixes** a problem `main` has right now: the handheld image no
  longer builds on Fedora 44's kernel 7.3.8, because the X20 speaker patch no
  longer applies there. The Fedora 45 build applies its own copy cleanly.
- What changes for you under the hood (already handled, listed so nothing
  surprises you): passwords are kept by **oo7** instead of gnome-keyring, the
  text console (Ctrl+Alt+F3) is drawn by **kmscon**, the Space-bar preview in
  Files has a new look (GNOME 51 rebuilt it), and GNOME 51 drops the very old
  NVIDIA "EGLStreams" path. Our driver doesn't use that path, so nothing changes.

## Step 1: try the test build on the bench

Skip this if the bench is already on `:45-testing`. To check, open a terminal
and type `bootc status`. If the line after `Booted image` ends in `:45-testing`,
you're already on it.

1. Open <https://github.com/stoneharborent/aquarius-os/actions>. The newest
   **Build AquariusOS** run on `fedora-45` must have a green tick.
2. In a terminal on the bench, type:

   ```
   sudo bootc switch ghcr.io/stoneharborent/aquarius-os-nvidia:45-testing
   ```

   It asks for your password, then downloads for a few minutes.
3. Restart the computer.

## Step 2: the bench list

Tick each one. If any fails, stop and say which one.

> **Also:** the five GNOME 51 defaults have their own short list — see the bench list in [`gnome-51-defaults.md`](gnome-51-defaults.md).

| # | What to do | It passes when |
|---|---|---|
| 1 | Run `~/ComfyUI/venv/bin/python "/run/media/rorobeckley/Internal Drive/Workflow/Branches/Animation/MoCap/Processing/gpu_stress.py"` | it prints **PASS** |
| 2 | Then run `journalctl -k \| grep -i xid` | it prints **nothing** |
| 3 | Open Claude Desktop and click any link | the browser opens it |
| 4 | Open Files, select a photo, press **Space** | a preview opens. Space again closes it |
| 5 | Open an app that remembers a password (or Settings, Online Accounts), log out and back in | the password is still remembered |
| 6 | Press **Ctrl+Alt+F3**, then **Ctrl+Alt+F1** (or F2) | a text login appears, then you're back on the desktop |
| 7 | Plug in a USB drive | it opens by itself and shows in the dock |
| 8 | Open DaVinci Resolve and play a clip | it opens and plays with sound |
| 9 | Launch Game Mode, start a game, return to the desktop | both directions work |
| 10 | Type `brew --version` in a terminal | it prints a version |
| 11 | On the Ally: install `aquarius-os-handheld:45-testing` the same way, play a video | sound comes out of the **built-in speakers** |

## Going back if something is wrong

```
sudo bootc rollback
```

Restart. You're back on exactly what you had before. To stop following the
test build for good:

```
sudo bootc switch ghcr.io/stoneharborent/aquarius-os-nvidia:latest
```

## Step 3: making Fedora 45 the real AquariusOS

When the whole list passes, the `fedora-45` branch is merged into `main`. From
then on, `:latest` is Fedora 45, and every AquariusOS computer gets it through
**GNOME Software** like any other update, with the old system kept for
`sudo bootc rollback`.

Before that merge:

- Any PR still open against `main` (#38 updates through GNOME Software, #41
  handheld installer, #44 xdg-utils) is either closed or moved to `fedora-45`.
  #44 can simply be closed: the merge brings xdg-utils.
- The bench should have spent at least a few days of normal work on
  `:45-testing`.
