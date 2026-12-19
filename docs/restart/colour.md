# Colour-managed screens — ICC profiles for your grading monitor, and `aq colour`

*Written 2026-12-18 (Fedora 45 feature branch `feat/f45-pro-media-colour`;
FEATURES 015 item 1). Assumes you have never used Linux.*

---

## The one-paragraph version

No two monitors show colour exactly alike. A **colour profile** (an "ICC
profile", a small file ending `.icc` or `.icm`) describes how one particular
monitor is off, so the computer can correct for it. GNOME loads the profile
you choose for each screen **every time you log in**, through a background
service called **colord**. AquariusOS now ships colord, the standard reference
profiles, and **ArgyllCMS** (the measuring engine calibrator pucks use), and
adds **`aq colour`** to set it all up from a terminal in plain English.
(`aq color` works too.)

**The honest caveat, up front:** this corrects the *desktop* — Files, the web
browser, photo apps, and the GNOME side of every window. **DaVinci Resolve does
its own colour management**, and on Linux its viewer does not use the
desktop's profile. For real grading, see
[Grading in Resolve](#grading-in-davinci-resolve--what-actually-matters) below.

---

## Step 1 — get a profile for your monitor

Pick one:

- **Measure it (best).** With a calibrator puck (Calibrite, Datacolor Spyder…),
  use **DisplayCAL** — install it from Aquarius Installer (search
  "DisplayCAL"), or use ArgyllCMS's own commands, which are already on the
  machine (`dispcal`, `colprof`). Plug the puck in, follow DisplayCAL's
  "Calibrate & profile", and it saves an `.icc` file. ArgyllCMS includes the
  rules that let you use the puck without being an administrator.
- **Use the monitor maker's profile.** Many makers (ASUS ProArt, BenQ, Eizo,
  Dell) offer an `.icc` for each model on their support page. It is a generic
  profile for the model, not your exact unit, but it is better than none.
- **Monitors with built-in calibration** (ProArt, Eizo ColorEdge, BenQ SW)
  can store their calibration *inside the monitor*. Then the computer should
  use no correction of its own — leave the profile on the automatic one.

## Step 2 — tell AquariusOS to use it

### With clicks

1. Open **Settings** → **Color**. (If your Settings has moved it, type
   "Color" in Settings' search box.)
2. Click your grading monitor, then **Add profile** → **Import file…**, and
   pick your `.icc` file.
3. Make sure the new profile is the one ticked for that monitor.

### With `aq colour`

1. Open a terminal (the Aquarius key, type "Terminal", press Return).
2. See your screens:

   ```
   aq colour list
   ```

   Each screen has a number, its name, and the profile it uses now
   ("automatic, from the screen itself" means no profile of yours).
3. Use your profile on, for example, screen 1:

   ```
   aq colour import ~/Downloads/ProArt-PA32UCX.icc 1
   ```

   Instead of the number you can type part of the name (`ProArt`). With only
   one screen you can leave it out. It says **Done** and applies straight
   away and at every login. Your file is copied into `~/.local/share/icc/`, so
   you can delete the download.

No password is needed, and it changes only your own account.

## Turning it off / undoing it

```
aq colour reset 1
```

puts screen 1 back on its own automatic profile (or Settings → Color → select
the profile → **Remove**). The `.icc` file stays in `~/.local/share/icc/` in
case you want it back; delete it from there to get rid of it for good.

---

## Grading in DaVinci Resolve — what actually matters

- **Resolve's viewer on Linux ignores the desktop profile.** Resolve has a
  "use display colour profile" option on Mac and Windows only. On Linux, what you see
  in Resolve's viewer on the GUI monitor is *not* corrected by GNOME's profile.
- **For real grading, use a monitoring card.** A Blackmagic DeckLink or
  UltraStudio sends a clean video signal straight to a calibrated reference
  monitor, bypassing the desktop entirely. That is the setup colourists trust.
- **Calibrate the reference monitor with a LUT, not an ICC.** DisplayCAL can
  make a 3D LUT; load it in Resolve under **Project Settings → Color Management
  → Video monitor lookup table**, or into the monitor itself if it supports it.
- **Without a monitoring card,** set the GUI monitor to its Rec.709 / sRGB
  mode, keep the profile automatic, and treat the viewer as a good preview, not
  a reference.

## HDR on GNOME 51

GNOME 51 can switch an HDR-capable monitor into HDR (**Settings → Displays →
High Dynamic Range**). HDR changes how GNOME handles that screen's colour, so a
profile measured with HDR **off** is not right with HDR **on**. For SDR
(Rec.709) work keep HDR off on the grading monitor; measure and grade in the
same mode. HDR grading in Resolve needs the monitoring-card route above.

---

## Bench list — check after updating

1. `aq colour list` → shows every connected monitor by name.
2. `aq colour import <your .icc> <grading monitor>` → says **Done**; Settings →
   Color shows the same profile ticked.
3. Log out and back in → the profile is still in use (`aq colour list`).
4. `aq colour reset <monitor>` → back to "automatic".
5. Plug in the calibrator and run `dispcal -?` in a terminal → it prints its
   help (ArgyllCMS is there). DisplayCAL sees the puck.

## Troubleshooting

| What you see | What to do |
| --- | --- |
| "The colour service (colord) is not available" | Log out and in. Still there: `systemctl status colord` and paste it into a bench log. |
| "does not know about any screen yet" | Wait ten seconds after logging in and try again. |
| "more than one screen" | Add the screen's number from `aq colour list`. |
| "is not a colour profile" | The file is not an ICC profile — download it again, or export it again from DisplayCAL. |
| "A different profile called … is already imported" | Rename your new file (add the date) and import again. |
| Colours look wrong after importing | `aq colour reset` the screen. A maker's profile for a different model, or a profile for HDR mode used in SDR, looks wrong. |
| The calibrator is not found | Unplug and replug it; check DisplayCAL's own instrument list. Paste `lsusb` into a bench log. |

---

## For whoever maintains this

- `build_files/87-pro-media-colour.sh` installs `colord`,
  `colord-extra-profiles`, `argyllcms`, and `gnome-color-manager` only if this
  Fedora still packages it; then reads back the packages, `colormgr`,
  `colord.service` and its D-Bus start file, ArgyllCMS's `dispcal`, the
  reference profiles, and runs `tests/test-colour.py` against the installed
  `/usr/libexec/aquarius-colour`.
- `aq colour import` uses `colormgr import-profile` to add the file, then
  colord's D-Bus interface (the same one Settings uses) to assign it.
  `reset` removes every profile a person added and keeps the automatic one made
  from the monitor's own description (colord's `DATA_source=edid`).
- Not checked by the build: a real monitor and puck — that is the bench list.
