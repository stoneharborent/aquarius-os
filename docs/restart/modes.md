# Edit Mode and Play Mode

*Written 2026-12-18. Assumes you have never used Linux.*

---

## The one-paragraph version

Three new icons in the app grid: **Edit Mode**, **Play Mode** and **Normal
Mode**. Click Edit Mode before a long edit or a render and the computer goes to
full power, stops showing notifications, holds back its background updates and
will not go to sleep by itself. Click Play Mode before a game on the desktop and
you get the same, plus the screen stays on. Click Normal Mode and every one of
those settings goes back to exactly what it was before. A small notification
tells you what changed each time. A restart always takes you back to Normal.

### Why "Play Mode" and not "Game Mode"

AquariusOS already has a **Game Mode**: Steam taking over the whole screen,
driven with a controller from the sofa (`aq game`, explained in
[`game-mode.md`](game-mode.md)). That closes your desktop. This new thing does
not. It leaves you on the desktop and just tunes the computer for what you are
about to do. Calling them both "Game Mode" would mean never being sure which
one somebody meant, so the desktop gaming profile is **Play Mode** and the
ordinary state is **Normal**. You can use both: Play Mode for a game in a window
on the desktop, Game Mode for the big-screen Steam experience.

---

## What each mode changes

| | Normal | Edit Mode | Play Mode |
| --- | --- | --- | --- |
| Power profile (the Balanced / Performance switch in the top-right menu) | whatever you had | **Performance** | **Performance** |
| Notifications | whatever you had | **Do Not Disturb** | **Do Not Disturb** |
| AquariusOS's background jobs (Homebrew's catalogue refresh, the DaVinci Resolve update check, the automatic OS update if you switched it on) | run as usual | **wait** | **wait** |
| GNOME Software downloading app updates by itself | whatever you had | **paused** | **paused** |
| Goes to sleep by itself when left alone | yes | **no** (the screen may still dim and lock) | **no, and the screen stays on** |

That last row is the only difference between the two. Both are kept in one
small settings file each so they can be tweaked later — see "Changing what a
mode does" below.

### What "Performance" means for your graphics card — honestly

- **On the NVIDIA PC:** the power profile mostly changes how the **processor**
  (CPU) behaves: it stops saving power and runs at full speed straight away.
  The NVIDIA graphics card is **not** changed by it. It does not need to be:
  the NVIDIA driver already raises the card to full speed by itself the moment
  Resolve, a game or an export asks for it, and lowers it again afterwards.
  AquariusOS deliberately does not touch the card's clock speeds.
- **On the handheld (ROG Xbox Ally X, AMD):** the processor and the graphics
  are one chip, and the power profile covers both. Performance there really
  does let the graphics run harder — and the battery go down faster.

---

## How to use it, click by click

### Switching Edit Mode on

1. Press the **Super** key (the one with the Windows logo, or Command on a Mac
   keyboard), or click **Show Apps** at the end of the dock.
2. Type **edit mode** (typing *render*, *focus* or *do not disturb* finds it
   too).
3. Click **Edit Mode**.
4. A notification appears for a few seconds, listing what was changed. That is
   the last one you will see until you go back to Normal.

**Play Mode** is the same, typing **play mode** (or *game*, *gaming*).

> Tip: right-click any of the three icons in the app grid and choose **Pin to
> Dock** to have it one click away.

### Going back to Normal

1. Press **Super** and type **normal**.
2. Click **Normal Mode**.
3. A notification lists what was put back.

You can also go straight from Edit Mode to Play Mode and back. Normal always
returns you to how things were **before the first one**, not to the one in the
middle.

### From a terminal

Open **Terminal** (Super, type *terminal*) and type one of:

```
aq mode edit
aq mode play
aq mode normal
aq mode status
```

`aq mode status` changes nothing; it tells you, in plain English, which mode is
on, what the power profile is, whether notifications are quiet, whether the
background jobs are waiting and whether the computer is being kept awake.

---

## How to turn it off or undo it

- **Click Normal Mode** (or `aq mode normal`). Everything goes back exactly:
  your power profile, your Do Not Disturb setting, your GNOME Software setting.
  If you had never touched one of those settings, it goes back to "never
  touched", not to a copy of the default.
- **Restart or log out.** A mode never survives either. When you log back in,
  AquariusOS notices that a mode was left on and puts everything back for you,
  silently.
- Nothing here runs unless you click it. If you never use the three icons, the
  only thing that ever happens is a check at login that finds nothing to do.

---

## Changing what a mode does

Each mode is a short text file AquariusOS ships, for example
`/usr/share/aquarius/modes/edit.conf`. You cannot edit that one (it is part of
the operating system), and you do not need to. Instead:

1. Open **Files**, press **Ctrl+H** to show hidden folders, and go to your Home
   folder → `.config` → `aquarius`. Make a folder there called `modes`.
2. In it, make a text file called `edit.conf` (or `play.conf`).
3. Put in it **only the lines you want different**. For example, to have Edit
   Mode keep the screen on too:

   ```
   KEEP_AWAKE=screen
   ```

4. The next time you click Edit Mode, your line is used and everything else
   comes from the shipped file. Delete your file to go back.

The choices (all explained at the top of the shipped file):

| Line | Choices |
| --- | --- |
| `POWER_PROFILE` | `performance`, `balanced`, `power-saver`, or `keep` (do not touch it) |
| `QUIET_NOTIFICATIONS` | `yes` / `no` |
| `HOLD_BACKGROUND` | `yes` / `no` — AquariusOS's own background jobs wait |
| `PAUSE_APP_DOWNLOADS` | `yes` / `no` — GNOME Software stops downloading updates |
| `KEEP_AWAKE` | `no`, `suspend` (never sleeps by itself), `screen` (never sleeps and never blanks the screen) |

---

## How it works, for the curious

- `/usr/libexec/aquarius-mode` does everything; the icons and `aq mode` both
  run it. Before changing anything it writes down what each setting was, in
  `~/.local/state/aquarius/mode/saved.json`. Going to a second mode never
  overwrites that note.
- "Which mode is on" and the "background jobs, please wait" flag live in a
  folder that is emptied when you log out and does not exist after a restart
  (`$XDG_RUNTIME_DIR/aquarius/`). That is what makes a mode impossible to
  forget about.
- **Background jobs:** each of our jobs has a one-line rule "skip this run if
  the flag exists". Going back to Normal starts, once, any job that was
  skipped. The automatic OS update (if you switched it on) checks for anybody's
  flag and simply runs at its next scheduled time.
- **Staying awake:** a small background service, `aquarius-mode-awake`, asks
  GNOME not to suspend (and, in Play Mode, not to blank the screen) for as long
  as it runs. It is a service so that it does not matter which window started
  it; it stops when you go back to Normal or log out. **It never blocks you**:
  choosing Suspend or Power Off from the menu yourself still works immediately.
- A restart while a mode is on: `aquarius-mode-login` runs at login, finds the
  saved note with no mode on, and puts everything back.

### Not done yet (follow-up)

- **A switch in the Quick Settings menu** (the top-right menu with Wi-Fi and
  the power profile). That needs a small GNOME Shell add-on, which is a
  separate piece of work; for now it is the three icons (pin them to the dock)
  and `aq mode`.

---

## Bench checklist after updating

1. Super → type *edit mode* → click it. A notification lists the changes. Open
   the top-right menu: the power button shows **Performance** and the bell has
   Do Not Disturb on.
2. `aq mode status` in a terminal says **Edit Mode is ON** and "Stay awake: on".
3. Click **Normal Mode**. The power profile and Do Not Disturb are back to what
   they were before step 1, and `aq mode status` says **Normal**.
4. Click **Play Mode**, leave the computer alone past your screen-blank time —
   the screen stays on. Click **Normal Mode**.
5. Click **Edit Mode**, then **restart**. After logging in, `aq mode status`
   says **Normal** and Do Not Disturb is off again.
6. On the handheld: Play Mode → `aq handheld status` shows the power profile
   changed; Normal puts it back.

---

## Troubleshooting

**I clicked a mode and saw no notification.** Notifications may already have
been on Do Not Disturb, or the notification arrived and went. Run
`aq mode status` — it is the source of truth.

**"Power: this computer does not offer 'performance'".** Some laptops only
offer Balanced and Power Saver. The mode still does everything else and leaves
the power profile alone.

**"Power: could not switch".** The power-profile service (tuned-ppd) is not
answering. Run `systemctl status tuned-ppd` and send the output to whoever is
helping you.

**The computer still went to sleep in Edit Mode.** Check `aq mode status` says
"Stay awake: on". If it says off, click Edit Mode again. Then run
`systemd-inhibit --list` in a terminal — you should see a line from
**AquariusOS**. Closing the laptop lid still sleeps; that is on purpose.

**Do Not Disturb is still on after Normal.** Run `aq mode normal` once more in a
terminal and read what it prints. If you switched Do Not Disturb on yourself
*while* in a mode, Normal still puts back the value from before the mode.

**I want a mode to do less.** See "Changing what a mode does" above — for
example `QUIET_NOTIFICATIONS=no` keeps your notifications in Edit Mode.
