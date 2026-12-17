# Quick Look: press Space to preview a file

Click a file in **Files** and press **Space**. A preview window pops up showing the file. You don't have to open it in an app first.

| Key | What it does |
|---|---|
| Space or Esc | Close the preview |
| Arrow keys | Move to the next or previous file. The preview follows. |
| Enter, or double-click | Open the file in its normal app |

It previews photos, video and audio, PDFs, plain text and code, and fonts. Anything else shows its icon with name, size and date.

## Where it comes from

The preview window is **Sushi**, GNOME's own previewer (Fedora package `sushi`). It's installed in step 40 (`build_files/40-gnome-desktop.sh`), next to Files.

Files doesn't draw previews itself. When you press Space, it sends a message over D-Bus, the desktop's internal messaging system, to whichever program owns the name `org.gnome.NautilusPreviewer`. Sushi owns that name. If no program does, Space silently does nothing, and that is what happened on AquariusOS before this was added (FEATURES 034).

## What the build checks

Step 40 fails the build if any of these is true:

- **No program claims the name:** Space would do nothing.
- **Two programs claim it:** which preview opens would be random.
- **The program it starts doesn't exist in the image.**
- **The claim belongs to something other than Sushi.**

## If Space does nothing

1. Make sure a file, not a folder, is selected, and that the Files window is the active one.
2. Open a terminal and run `grep Exec /usr/share/dbus-1/services/org.gnome.NautilusPreviewer.service`. It prints the program that should start. Run that program yourself with a file after it, for example `/path/it/printed ~/Pictures/photo.jpg`. If an error appears, that error is the real problem.
3. Quit Files completely and reopen it, so it looks for the previewer again: run `nautilus -q`, then open Files.

## The full viewer

Sushi is only the quick look. A separate **Aquarius Preview** app, for opening any file in a simple viewer like the Mac's Preview, is being built in `Branches/Apps/Aquarius Preview/` and is not in the image yet.
