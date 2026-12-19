# Five GNOME 51 defaults — what they do and how to change them

*Written 2026-12-18, for the Fedora 45 / GNOME 51 images. Royce approved all
five that day. Written for somebody who has never used Linux.*

GNOME 51 (the desktop in Fedora 45) added a few new switches. AquariusOS now
comes with five of them already set the way Royce chose. Every one is a
**starting point, not a lock**: change it in Settings and your choice wins,
forever, through every update.

> **A word you'll see below: "default".** It means "what a setting is before
> anybody has touched it". If you've already flipped one of these switches
> yourself, your answer stays — the new default only reaches settings you never
> changed. Each section says how to go back to the AquariusOS answer.

---

## The five, in one table

| # | What | Desktop PCs | The handheld (ROG Ally) |
|---|---|---|---|
| 1 | Touchpad turns off while a mouse is plugged in | on | on |
| 2 | Reduced Motion (calmer animations) | off | **on** |
| 3 | Auto Rotate (screen turns with the machine) | — (no motion sensor) | **on** |
| 4 | Bazaar, a second app store | ticked in the app chooser | ticked in the app chooser |
| 5 | PDFs open in Papers (which can sign them) | yes | yes |

---

## 1. The touchpad switches off when a mouse is plugged in

**What it does.** On a laptop, the moment you plug in a mouse (USB or
Bluetooth), the touchpad stops responding, so a palm resting on it can't throw
your cursor across a timeline. Unplug the mouse and the touchpad is back
instantly. A desktop PC has no touchpad, so there this does nothing.

**Where to change it.**

1. Open **Settings** (the gear icon in the dock).
2. Click **Mouse & Touchpad**, then the **Touchpad** tab at the top.
3. Find **Disable Touchpad When Mouse Is Plugged In** and flip the switch.

**Go back to the AquariusOS answer** — open **Terminal** and type:

```
gsettings reset org.gnome.desktop.peripherals.touchpad send-events
```

---

## 2. Reduced Motion — off on desktops, on on the handheld

**What it does.** GNOME 51 has two separate switches, and they're easy to mix
up:

- **Animations** — all movement on or off.
- **Reduced Motion** — animations stay, but the big sliding and zooming
  movements become short, gentle fades. GNOME 51 respects this everywhere: the
  desktop itself (opening the app grid, switching workspaces) and every modern
  GNOME app.

AquariusOS keeps **Animations on** on every image. **Reduced Motion is off** on
the desktop PCs and **on** on the handheld, where a 7-inch screen a foot from
your face makes big sweeps a lot to take in.

**Where to change it.**

1. Open **Settings**.
2. Click **Accessibility**.
3. Find **Reduced Motion** and flip it. (If you don't see it on the first
   page, type **motion** in the search box at the top of Settings.)

**Go back to the AquariusOS answer:**

```
gsettings reset org.gnome.desktop.a11y.interface reduced-motion
```

---

## 3. Auto Rotate on the handheld

**What it does.** Turn the handheld on its side and the desktop turns with it,
like a phone. This only exists on machines with a motion sensor, so desktop PCs
don't have the switch at all.

**⚠️ Desktop mode only.** In **Game Mode** (the Steam console screen) the
picture never rotates — Game Mode ignores the motion sensor by design. Rotation
works when you've switched the handheld to its desktop.

**Where to change it.**

- **Quickest:** click the top-right corner of the screen (the battery and
  volume icons). The **rotation lock** button is in that menu. Lit up means
  *locked* (no turning).
- **Or:** **Settings** → **Displays** → **Auto Rotate**.

**Go back to the AquariusOS answer:**

```
gsettings reset org.gnome.settings-daemon.peripherals.touchscreen orientation-lock
```

**How it works underneath** (only if you're curious): a small program called
`iio-sensor-proxy` reads the motion sensor and tells GNOME which way up the
screen is. It's built into the handheld image. The desktop images don't ask for
it; if another package happens to bring it along, it simply has nothing to
read.

---

## 4. Bazaar — a second app store, next to GNOME Software

**What it is.** Bazaar is a fast app store for Flatpak apps — the kind of app
that comes from Flathub, which is where nearly all the creator apps come from.
In GNOME 51 it joined **GNOME Circle**, GNOME's list of apps it vouches for. It
is good at browsing, and it shows you clearly what an app is allowed to reach
(your files, your camera, the internet) **before** you install it.

**How you get it.** The first time you log in, the app chooser opens. Bazaar is
in the **Utilities** group and is **already ticked**. Leave it ticked and it
installs with the rest. If you unticked it, you can get it any time:

1. Open **Terminal** and type `aq apps`, **or** open **Aquarius Installer**.
2. Find **Bazaar** under **AquariusOS suggests** and install it.

It is **not on the dock** — apps that arrive after the system is built can't be
pinned in advance. To pin it yourself: open the app grid, right-click
**Bazaar**, choose **Pin to Dash**.

**⚠️ GNOME Software is still the place that updates AquariusOS itself.**
Bazaar only handles Flatpak apps. System updates — the new version of
AquariusOS — still come through **GNOME Software**, exactly as described in
[`updater.md`](updater.md). Both stores see the same Flatpak apps, so an app
installed in one shows up as installed in the other, and updating it in either
is fine.

**To remove Bazaar:** open **Aquarius Installer** (or `aq apps`), find Bazaar,
and remove it. It won't come back by itself.

---

## 5. PDFs open in Papers — and Papers can sign them

**What it does.** Double-clicking any PDF opens **Papers**, GNOME's PDF reader,
even if you later install a browser or another app that also offers to open
PDFs.

**How to sign a PDF (new in GNOME 51).**

1. Double-click the PDF. It opens in Papers.
2. Scroll to where the signature goes.
3. **Right-click** on the page at that spot and choose the **signature**
   option.
4. Draw your signature with the mouse, touchpad or touchscreen, then place it.
5. Save the document (**Ctrl+S**, or the menu at the top right).

Keep a copy of the unsigned original if it matters — save the signed one under
a new name.

**To open PDFs with something else.**

1. In **Files**, right-click any PDF and choose **Open With…**.
2. Pick the app and switch on **Always use for this file type**.

Your choice is personal and wins over AquariusOS's from then on.

---

## Bench list (after updating to a build with these)

Tick each one. If any fails, say which number.

| # | What to do | It passes when |
|---|---|---|
| 1 | On a laptop: plug in a mouse, then swipe the touchpad. Unplug, swipe again | the touchpad does nothing with the mouse in, and works again without it |
| 2 | Desktop PC: **Settings → Accessibility** | **Reduced Motion** is **off**. Opening the app grid zooms in as usual |
| 3 | Handheld (desktop mode): **Settings → Accessibility** | **Reduced Motion** is **on**, and opening the app grid fades instead of zooming |
| 4 | Handheld (desktop mode): turn it on its side | the desktop rotates within a couple of seconds. The rotation-lock button is in the top-right menu |
| 5 | Handheld: switch to Game Mode and turn it on its side | the picture does **not** rotate (expected) |
| 6 | Make a new test account, log in, look at the app chooser | **Bazaar** is listed under Utilities and is ticked. After install, it opens and lists Flathub apps |
| 7 | Open **GNOME Software → Updates** | it still offers AquariusOS updates (Bazaar didn't replace it) |
| 8 | Double-click any PDF | it opens in **Papers**. Right-click a page: a signature option is there |

On an **existing** account, items 2–4 show *your* old answer if you'd ever
touched those switches. Use the `gsettings reset` lines above, or check on a
new account.

---

## If something isn't right

**A switch shows the "wrong" value on your own account.** That's almost always
because you (or an app) changed it before. Run that section's `gsettings
reset` line, then log out and back in.

**Auto Rotate does nothing on the handheld.** In Terminal:

```
systemctl status iio-sensor-proxy
```

It should say **active (running)**. If it says *inactive*, the motion sensor
wasn't detected — restart once and try again, then report it with that output.
Also check the rotation-lock button in the top-right menu isn't lit.

**Bazaar isn't in the app chooser.** Run `aq apps list` in Terminal and look
for `io.github.kolunmi.Bazaar`. If it's missing, the image is older than this
change.

**A PDF opens in something other than Papers.** You (or an app) picked a
personal default. Fix it with **Open With… → Papers → Always use for this file
type**, as in section 5.

---

## For whoever maintains this (not needed to use it)

- Every-image settings:
  `system_files/usr/share/glib-2.0/schemas/zz1-aquarius-50-gnome51.gschema.override`.
- Handheld-only settings:
  `handheld_files/usr/share/glib-2.0/schemas/zz1-aquarius-91-gnome51-handheld.gschema.override`
  — named `zz1-aquarius-91-…` (not `zz2-…`) so the existing `--strict` compile
  and the CI "ours sort last" check pick it up without changing their file
  patterns. It sorts after every desktop file, so its answers win.
- `build_files/50-aquarius-desktop.sh` looks each setting up in the image's own
  GNOME **before** compiling, fails with a sentence naming the fallback if one
  is missing, then reads the values back. It also asks `xdg-mime` what opens a
  PDF.
- `build_files/78-handheld.sh` (section 4a) installs `iio-sensor-proxy`, checks
  its service and udev rule, checks `orientation-lock` and `reduced-motion`
  exist, and reads the handheld's values back after compiling.
- Bazaar: `system_files/usr/share/flatpak/preinstall.d/aquarius-creator-apps.preinstall`
  and `system_files/usr/share/aquarius/apps/catalog.ini` — step 64 fails the
  build if the two disagree.
- PDFs: `system_files/etc/xdg/mimeapps.list` (`org.gnome.Papers.desktop`).
- **If GNOME ever renames `reduced-motion`:** the build says so. Fallback: drop
  those lines and, on the handheld only, set
  `org.gnome.desktop.interface enable-animations=false` (the old all-or-nothing
  switch) instead.
