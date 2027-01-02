# Aquarius Keys — Mac-style keyboard shortcuts

> ## ⚠️ THE KEYBOARD ONLY — 17 September 2026
>
> This choice used to move the **window buttons** as well: pick Mac and the
> close, minimise and maximise buttons went to the LEFT of every title bar; pick
> Windows and they went back to the right. **That half is gone.** Royce dropped
> it on 17 September 2026.
>
> **Why, honestly:** some applications draw their own title bar instead of
> letting the desktop draw it, and those applications simply ignored the switch
> — Chrome, installed as a Flatpak, was the one that showed it on the bench. So
> choosing Mac gave you buttons on the left in most windows and on the right in
> a few, which looks like a broken computer rather than a choice made. Royce's
> rule is that if it cannot be universal, it goes.
>
> **So: the buttons are always on the right now** — minimise, maximise, close,
> with close on the outside — on GNOME and on KDE Plasma, for everybody, in
> both keyboard styles. There is nothing to set and nothing to choose.
>
> **The Mac/Windows switch is about the keyboard and nothing else.** Everything
> else on this page is unchanged.
>
> If your buttons are already on the left because you chose Mac before this
> date, AquariusOS puts them back for you, once, the next time you log in. It
> only undoes its own handwriting — if you moved them yourself to some other
> arrangement, that is left exactly as you set it.

> ## ⚠️ GNOME ONLY — 19 October 2026
>
> KDE Plasma left AquariusOS on 19 October 2026 ([`desktops.md`](desktops.md)).
> Everything on this page about **KDE Plasma** — the "Mac or Windows" page in
> its System Settings, `/etc/xdg/kglobalshortcutsrc`, KRunner on Command-Space —
> is history. The keyboard itself is unchanged: the remapper, `mac.yaml`,
> `aq keys`, and the switch in GNOME's top-right menu all work exactly as
> described.

> ## ⚠️ TWO DESKTOPS NOW — 15 September 2026 *(until 19 October 2026)*
>
> Everywhere below that says **"the Aquarius Session"** or **"the Aquarius
> Desktop"**, read **"KDE Plasma"**. That desktop was retired on 2026-09-15 and
> GNOME and KDE Plasma took its place — see [`desktops.md`](desktops.md).
>
> **Nothing about the keyboard itself changed.** The remapper, `mac.yaml`, the
> Mac/Windows switch, `aq keys`, and the two builds of xremap (one for GNOME,
> one for everything else) are all exactly as this page describes. Plasma uses
> the `wlroots` build — the name is about the *protocol* it asks windows with,
> which KWin speaks and GNOME does not.
>
> **What did change, and it is the good news:** the three keys that belong to
> the desktop rather than to the app now work on BOTH.
>
> | Key | GNOME | KDE Plasma |
> |---|---|---|
> | **Command-Tab** / **Command-Shift-Tab** | out of the box | added by `/etc/xdg/kglobalshortcutsrc`, beside KWin's own Alt-Tab |
> | **Command-\`** | out of the box | same |
> | **Control-Command-Q** (lock) | added by `zz1-aquarius-40-keys.gschema.override` | added by `/etc/xdg/kglobalshortcutsrc` |
> | **Command-Space** | **not bound** — GNOME already uses it for "switch keyboard layout", and taking that away is Royce's call, not a side effect | opens KRunner |
>
> ⚠️ **The lock is Control-Command-Q, not Command-L, and it has to be.** This
> file remaps Command-L to Control-L ("jump to the address bar", which is what
> it does on a Mac) before the desktop ever sees it — so a lock on Super+L would
> silently never fire in Mac mode. `Super+L` still works in Windows mode.

*Written 2026-09-03, for Phase R2's "Aquarius Keys" follow-up. Assumes you have
never used Linux.*

---

## The one-paragraph version

AquariusOS types like a Mac. **Copy is Command-C.** Quit is Command-Q. Search is
Command-Space. This is switched on out of the box, on every account, and one
command turns it off again:

```
aq keys windows
```

Since 2026-09-04 nobody has to *discover* that. The first step of the
[welcome](welcome.md), on a new account's first login, is the question "How
should keyboard shortcuts work?" — two cards, **Mac** already chosen, with the
line *Copy is ⌘C* under them. Whichever card is chosen, Continue runs exactly
the command above. This page is still the full story.

No other Linux operating system does this. It is one of the reasons to use
AquariusOS instead of Fedora with a nice wallpaper.

---

## Which key is Command?

On a PC keyboard, **the key immediately to the left of the space bar** — the one
printed `Alt`. That is Command now.

The key printed with the Windows logo becomes **Option**.

```
     Before        Ctrl  |  Win  |  Alt  |     SPACE     |  Alt  |  Win  | Ctrl
     After         Ctrl  | Option| Command|    SPACE     |Command| Option| Ctrl
     On a Mac      Ctrl  | Option| Command|    SPACE     |Command| Option
```

**Why the position and not the label.** Royce decided this on 3 September 2026,
and it is worth understanding, because the other answer is also defensible.
Muscle memory for Command lives in the thumb, not in the eye: a Mac user's left
thumb drops onto the key beside the space bar without looking. On a PC keyboard
that key is Alt. If we had made the *Windows* key Command — matching the label,
because both are the "Super" key underneath — every copy and paste would need a
conscious decision for the first month.

So the keys are swapped by position, and the printing on them is wrong. Royce's
bench keyboard is labelled for both Command and Alt, which is the easy case.

**Apple keyboards are detected and left completely alone.** If you plug in an
Apple keyboard — wired or Bluetooth — nothing is swapped, because Linux already
reads its Command key as Command and its Option key as Option. The detection is
by manufacturer number and by name, and it happens per keyboard, so an Apple
keyboard and a PC keyboard plugged into the same machine both behave correctly
at the same time.

---

## The fifteen you will actually use

| You press | It does | Notes |
| --- | --- | --- |
| **Command-C** | Copy | In a terminal this copies too — see below |
| **Command-V** | Paste | |
| **Command-X** | Cut | |
| **Command-Z** | Undo | Command-Shift-Z redoes |
| **Command-A** | Select all | |
| **Command-S** | Save | Command-Shift-S is Save As |
| **Command-F** | Find | Command-G finds the next one |
| **Command-W** | Close the tab | |
| **Command-Q** | Close the window | See "Command-Q is not quite Quit" |
| **Command-T** | New tab | Command-Shift-T reopens the one you closed |
| **Command-Space** | The Aquarius search palette | The Mac's Spotlight key, doing the Mac's Spotlight job |
| **Command-Tab** | Switch apps | |
| **Command-Left / Right** | Start / end of the line | Add Shift to select on the way |
| **Option-Left / Right** | One word at a time | "Option" is the Windows key now |
| **Command-Shift-3 / 4** | Screenshot / screenshot an area | Opens the normal screenshot window |

A few more that are there and worth knowing: Command-B, Command-I and Command-U
for bold, italic and underline; Command-plus, Command-minus and Command-0 for
zoom; Command-comma for an app's settings; Command-P to print; Command-R to
reload; Command-L to jump to a browser's address bar; Command-Backspace to
delete the word behind the cursor; Command-Up and Command-Down for the top and
bottom of a document; Command-[ and Command-] for back and forward.

**Command and a number, and Command-D, E, J, K, Y, \\, / and Return** go to the app,
which decides what they mean. In Writer, Command-1 to Command-7 make a line a
scene, an action, a character and so on, and Command-E is Compile. In a browser
Command-1 is the first page, and Command-D keeps a page. *(Since 29 December
2026. Before that they did nothing, or opened an app from GNOME's dock.)*

**Control and Command together** belong to the desktop, never to an app.
**Control-Command-Q locks the screen.** On a Mac, Control-Command-D starts
dictation. In the MiracleOS desktop, Control-Command-F gives a window the whole
screen and takes it back. Command-H alone puts the window away.

The complete list, with a plain-English note on every single rule, is the file
itself: `system_files/usr/share/aquarius/keys/mac.yaml`.

---

## ⭐ The switch, without a terminal

*Added 16 September 2026.*

You do **not** have to type anything to change this. There is a switch in
GNOME's top-right menu, and it is the same switch as `aq keys` — change it in
one place and every other place agrees, straight away, with no logging out.

### On GNOME

1. Click the **top-right corner of the screen**, where the Wi-Fi, battery and
   volume icons are. A panel drops down.
2. Find the tile labelled **"Mac-style keys"**. Under the label it says which
   one you are on right now — **Mac** or **Windows**.
3. **Click the tile** to swap to the other one. That is the whole thing.
4. If you would rather pick than swap, click the **small arrow** on the right
   of the tile. A little menu opens listing **Mac** and **Windows**, with a tick
   beside the one that is on. Click either.

### On KDE Plasma — retired 19 October 2026

From 16 September to 19 October 2026 KDE Plasma had the same switch as a page
called "Mac or Windows" in its System Settings. Plasma is no longer in the
image, and the page went with it.

### What the switch changes

Exactly what `aq keys` changes, because it *is* `aq keys` — the switch runs the
same command you would have typed. And that is now **one thing only**:

- **the keyboard**: Copy is ⌘C on Mac, Control-C on Windows.

Nothing on the screen moves. The close, minimise and maximise buttons stay on
the **right** of every title bar in both styles.

Until 17 September 2026 this switch moved those buttons too. It was dropped
because it could not be made to work everywhere: applications that draw their
own title bar — Chrome's Flatpak was the one the bench caught — never followed
it, so some of your windows moved and some did not. One fixed side for everybody
is the honest version of that.

### If the switch is not there

- **On GNOME, no "Mac-style keys" tile in the top-right panel.** Open the
  **Extensions** app and check that **"Mac or Windows"** is switched on. GNOME
  switches add-ons off if it decides one misbehaved.
- **"I do not see the switch" on an account that has been here a while.** This
  was a real bug, found on the bench on 2026-09-17. The image ships a list of
  add-ons that are switched on, but that list is only a *default* — it applies
  to an account that has never changed the list itself. The keyboard's own login
  script changes it (it switches on the add-on that reports which app you are
  typing into), so from an account's very first login it has its own copy, and
  anything we add to the image's list afterwards never reaches it. The result
  was an add-on that was installed, listed, and switched off.

  It is fixed: the same login script now switches our toggle on as well, once
  per account. If you are on an older install and the tile still is not there,
  one line in a terminal does it by hand:

  ```
  gnome-extensions enable aquarius-keys@stoneharborent.github.io
  ```

  Log out and back in, and the tile is in the quick settings menu. Switching it
  off in the Extensions app after that stays off — the script only ever does
  this once per account.

- **It still works from a terminal**, with the commands in the next
  section. Nothing about the keyboard depends on the switch; the switch is only
  a way of reaching it.

### Where it lives, for the record

| Desktop | What it is | In this repo |
| --- | --- | --- |
| GNOME | a small add-on of ours, `aquarius-keys@stoneharborent.github.io` | `system_files/usr/share/gnome-shell/extensions/` |
| ~~KDE Plasma~~ | ~~a System Settings page, `kcm_aquariuskeys`~~ — retired 2026-10-19 with Plasma | was `kcm/aquarius-keys/` and `build_files/73-keys-kcm-build.sh`; in git history |

It does not store the setting itself. It reads the same file `aq` reads —
`~/.config/aquarius/keys.conf` — and changes it by running `aq keys`. There
is one owner of this setting and it is `/usr/bin/aq`.

---

## Switching it off, and back on

The same two choices, typed. Everything the switch above does, these do — it is
the same command.

```
aq keys windows     the normal Linux and Windows shortcuts — Copy is Control-C
aq keys mac         back to Mac shortcuts
aq keys status      which one am I on, and is it actually working?
```

**It takes effect immediately.** You do not log out, you do not restart, you do
not close your apps. The next key you press uses the new rules.

The setting is **yours alone**. It is one line in a file in your own home
folder, `~/.config/aquarius/keys.conf`, so two people sharing the machine can
have different answers.

### Turning it off completely

`aq keys windows` already means nothing is remapped at all — there is genuinely
nothing between your keyboard and your computer in that mode. But if you want
the machinery gone as well:

```
systemctl --user mask --now aquarius-keys
```

and to bring it back:

```
systemctl --user unmask aquarius-keys
systemctl --user start aquarius-keys
```

`mask` rather than `disable` is deliberate, and the reason is in the next
section.

---

## Why terminals behave differently

In a terminal, **Control-C does not mean copy. It means stop.** It is how you
interrupt a program that is running away with itself, and it has meant that for
fifty years. Every rendering job, every long copy, every stuck command is ended
with Control-C.

So if Command-C simply became Control-C everywhere, then copying a line of
output in a terminal would kill whatever was running in it.

macOS solved this decades ago by keeping the two separate: Command-C copies,
Control-C interrupts. Linux terminals solved it differently, with Control-Shift-C
to copy. AquariusOS gives you the Mac's answer on top of the Linux one:

| In a terminal | What happens |
| --- | --- |
| **Command-C** | Copies the selected text |
| **Control-C** | Interrupts the running program, exactly as always |
| **Command-V** | Pastes |
| **Command-T / W / N** | New tab / close tab / new window |
| **Command-1 to 9** | Goes to that tab |
| **Command-D, E, J, K, Y, [, ], \\, /, Return** | Nothing. As Control keys they would end the terminal, kill a program or throw a line away, so they are kept out |

**The physical Control key is never touched by any of this.** Not in terminals,
not anywhere. Nothing that was a Control shortcut before has been taken away —
the Mac shortcuts are added alongside.

The apps treated as terminals are listed by name in `mac.yaml`: Ptyxis (the one
AquariusOS ships), GNOME Console, Alacritty, foot, kitty, ghostty, Konsole,
GNOME Terminal and xterm.

### The piece this depends on

Knowing that the focused window *is* a terminal is the hard part, and each
desktop answers it differently:

- **In the Aquarius Session** the compositor is asked directly. It works.
- **On GNOME** nothing is allowed to ask — GNOME closed that door for everyone,
  for security reasons. The answer is a small GNOME add-on called "Xremap",
  which AquariusOS ships and switches on for your account automatically the
  first time you log in. You will see it in the Extensions app. **If you turn it
  off there, the terminal exception stops working**, and Command-C in a terminal
  becomes an interrupt.

---

## Files (the file manager) behaves differently too

Four shortcuts that mean something specific in a file manager:

| You press | It does |
| --- | --- |
| **Command-Backspace** | Move to the Bin |
| **Command-Down** | Open the selected item |
| **Command-Up** | Go up to the folder above |
| **Command-I** | Get Info (Linux calls it Properties) |

Everything else about Files — copy, paste, select all, new window — is the same
as everywhere.

### MiracleOS' own Files and its own browser

On the MiracleOS desktop there are two apps of our own. The keys stand in their
menus, and all of them work. These are the ones that mean something else there
than in other apps:

| You press | In our Files | In our browser |
| --- | --- | --- |
| **Command-Up** | The folder above | |
| **Command-Down** | Open what is chosen | |
| **Shift-Command-.** | Show the hidden files, or hide them again | |
| **Command-Y** | | History |
| **Shift-Command-Y** | | Downloads |

They are the keys that the Finder and Safari have for it. Command-H is not among
them, because on a Mac it puts the window away, and here it does so too.

### In a browser

From one page to the next, in our own browser, in Firefox and in Chrome:

| You press | It goes to |
| --- | --- |
| **Shift-Command-[** or **Option-Command-Left** | The page before this one |
| **Shift-Command-]** or **Option-Command-Right** | The page after it |

Everywhere else these keys stay what they are. In DaVinci Resolve, Shift, Command
and a bracket trim a clip.

---

## Command-Q is not quite Quit

On a Mac, Command-Q quits the whole application. On Linux there is no such
thing: an app is its windows.

So Command-Q sends **Alt-F4**, which is the "close this window" instruction the
window manager itself listens for. That works even in apps that have no Quit
shortcut of their own, which is why it was chosen over sending Control-Q. In
practice almost every Linux app quits when its last window closes, so the two
behave the same. An app with three windows open needs three Command-Qs.

---

## How to exclude an app

Some programs should be left alone entirely: games, which read the keyboard
directly and expect the keys the player configured, and apps built on Linux
around the Control key where the muscle memory really is a Linux one.

Already excluded, out of the box:

- Blender
- OBS Studio
- Steam, **and every game Steam launches**
- gamescope, Lutris, Heroic

### DaVinci Resolve is deliberately **not** on that list

It was until 8 September 2026, and the reason it stopped is worth reading before
anybody puts it back.

The old reasoning was "a professional app where you have years of Control-key
muscle memory". That is true of somebody who learned Resolve on Linux. It is not
true of Royce, whose years of Resolve are **Mac** years — Command-S, Command-Z,
Command-B. On Linux those same commands are Control keys, so excluding Resolve
meant Command did nothing at all inside the one application this operating
system exists for, while working perfectly in Files and Firefox two windows
away. A seam, and one we had put there ourselves.

So Resolve follows the setting, like everything else:

| The OS is set to | Inside Resolve |
|---|---|
| **Mac** | Command-S saves, Command-Z undoes, Command-C copies — the same keys as everywhere else on the machine, and the same keys as on a Mac. |
| **Windows** | Nothing is remapped anywhere. The remapper does not even run. Resolve has the Control keys it always had. |

There is no third state and no setting of its own.

**If you genuinely want Resolve left alone**, add `resolve` back to the `not:`
list described below. The build will fail with a message saying this decision is
being reversed, which is on purpose — remove that check in
`build_files/75-aquarius-keys.sh` at the same time, and say why.

To add one, edit the `not:` list in the block named *"The Mac shortcut set"* in
`system_files/usr/share/aquarius/keys/mac.yaml`, and rebuild the image. The list
is commented and it is meant to be edited.

To find out what an app calls itself, click on its window and then:

```
xremap-wlroots --list-windows        # in the Aquarius Session
```

On GNOME that command cannot work (the closed door again). There, watch the
service's log while you click between windows:

```
journalctl --user -u aquarius-keys -f
```

and temporarily remove `--no-window-logging` from
`/usr/libexec/aquarius-keys-run` so it prints the names.

---

## What this costs you

Written down honestly, because every one of these is a real trade:

- **Super-Left and Super-Right no longer tile a window.** GNOME uses those to
  snap a window to half the screen; we use them for start-of-line and
  end-of-line, which a Mac user reaches for far more often. Drag a window to the
  edge of the screen instead, or use the window menu.
- **Super-A no longer maximises a window** in the Aquarius Session, because
  Command-A has to be Select All.
- **Super and a number no longer opens an app from GNOME's dock** (since 29
  December 2026). Command-1 goes to the app you are in: a page in a browser, a
  scene in Writer.
- **The right-hand Alt key becomes a second Command key.** On a US layout that
  key does nothing anyway. On an international layout it is AltGr and it is how
  accented characters are typed — if you use one, delete the two lines marked in
  `mac.yaml`.
- **Anyone sitting at the machine can read every key typed on it.** That is what
  remapping keys *is*, and every tool that does this has the same property. See
  "How the permission works" below for why our version is the narrow one.

---

## ⚠️ Reading a rule isn't pressing a key — the lock that never locked (29 December 2026)

Control-Command-Q is the lock key. The rules said nothing about it, the build
checked that they say nothing about it, and everybody was content. **On a
keyboard it did something else: it asked Linux for a black text screen.**

A rule also counts when you hold *more* than it says. `Super-f: C-f` is written
for Command-F, and Command-Shift-F lands there as well and arrives as
Control-Shift-F, which is what you want. In the same way Control-Command-Q landed
at the rule for Command-Q. That one says Alt-F4, Control was held besides, and
Control-Alt-F4 is how Linux is asked for its fourth text screen.

**If you ever end up on one,** your work is still there. Control-Option-F1 or
Control-Option-F2 goes back to the desktop. On a MacBook hold **fn** as well.

Two things came out of it:

1. **Command-Q and Command-D are in a block of their own** with
   `exact_match: true`. Such a block only takes exactly what it says. Any key that
   the desktop has with Control and Command goes there. The top of `mac.yaml`
   explains how a rule is found.
2. **The rules are asked, not read.** `tests/keys-arrive.table` has a line for
   every key: the app in front, what somebody presses, what arrives.
   `tests/test-keys-arrive.sh` puts all of them to the real keyboard program, as
   an Apple keyboard and as a PC keyboard. GitHub does it whenever a rule
   changes. If you change one, change its line in the table too.

---

## ⚠️ The terminal that wasn't one after unlocking (29 December 2026)

On GNOME the remapper asks the add-on "Xremap" which app is in front. GNOME
switches add-ons off at the lock screen, and on again after it. **Sometimes this
one came back deaf: 20 times out of 150 when we tried it.** Until the next lock
the remapper knew no app at all. In most apps you don't notice. In a terminal
Command-C interrupted the program instead of copying.

`build_files/74-xremap-build.sh` changes one line of the add-on now, and says why
there. After that it answered 150 times out of 150.

To see whether it has ever happened on a computer:

```
journalctl --user -u aquarius-keys | grep "updated to the latest version"
```

If nothing comes back, it hasn't. (The words are the remapper's own. The add-on is
the latest version.)

---

## Testing it on the bench

Royce's bench keyboard is labelled for both Command and Alt, so the physical key
is easy to find. Work down this list; it is the exit test for this piece of
work.

1. **Firefox** — Command-C and Command-V copy and paste. Command-T opens a tab,
   Command-W closes it, Command-L jumps to the address bar.
2. **Files** — Command-C on a file, Command-V in another folder. Command-Down
   opens a folder, Command-Up goes back. Command-Backspace moves to the Bin.
3. **Ptyxis (the terminal)** — the important one:
   - run something long, e.g. `sleep 300`
   - press **Control-C**. It must stop. If it does not, stop and read the
     "terminals behave differently" section above.
   - select some text, press **Command-C**, then **Command-V**. It must paste
     rather than interrupt.
   - press **Command-D**. Nothing may happen. If the terminal closes, the
     remapper does not know that this window is a terminal.
   - lock the screen, unlock it, and try both again.
4. **Command-Space** opens the search palette.
5. **Command-Tab** switches apps. **Command-`** switches between windows of the
   same app. (Both work on GNOME today. See the known gap below for the Aquarius
   Session.)
6. **Command-Q** closes the front window. **Control-Command-Q** locks the
   screen: you see the lock, not a black screen with text.
7. **Command-Shift-4** opens the screenshot tool with an area selection.
8. **Switch live**: `aq keys windows`, then immediately Control-C to copy in
   Firefox — no logging out. Then `aq keys mac` and check Command-C again.
9. **DaVinci Resolve follows the OS setting** — changed 2026-09-08, and this is
   the item to spend real time on.
   - In **Mac mode**: Command-S saves the project. Command-Z undoes. Command-C
     and Command-V copy and paste a clip on the timeline. Command-B does a blade
     cut. They should feel like the Mac, because that is the whole point.
   - In **Windows mode** (`aq keys windows`): the same jobs are Control-S,
     Control-Z, Control-B, and nothing is remapped at all.
   - ⚠️ **AND THE OPTION/ALT-HEAVY ONES, WHICH ARE THE RISK.** Aquarius Keys
     swaps the two keys beside the space bar in Mac mode, so the key that used
     to send Alt now sends Super and the Windows-logo key sends Alt. Resolve
     leans on Alt more than almost any other application: **Alt+drag** to make a
     copy of a clip, Alt with the arrow keys to nudge, the trim tools, and the
     Option-modified trims on the edit page. Try each of those with the physical
     key that is *labelled* Option on the bench keyboard, in both modes, before
     this item is called done. If any of them does the wrong thing, say which —
     it is a rule to add to `mac.yaml`, not a reason to exclude Resolve again.
10. **`aq keys status`** — should say Mac, say it is running, name the desktop,
    and — this line is new — say **how many keyboards it has hold of**. On the
    bench that should be two: the K780 and the Razer. "Running: yes" with no
    keyboards listed is the 2026-09-03 failure, and it now says so out loud.
11. **The two-session regression check.** This is the one that would have caught
    the 2026-09-03 bug, so do it every time:
    - log into **GNOME**, check Command-C copies in Firefox
    - log out, log into the **Aquarius Desktop**
    - open a terminal and run `aq keys status` **immediately**
    - it must say running, with both keyboards, without you touching
      `aq keys` at all
    - Command-C must copy in Firefox straight away

If something does not work, the first thing to read is always:

```
journalctl --user -u aquarius-keys -b
```

It is written in sentences.

---

## ⚠️ "It came up in Windows mode" — the 2026-09-03 bug, and what it really was

**This is the most useful page in this document, because the symptom lies.**

At the first login of the bench test, Royce found the keyboard behaving as
though Mac mode were switched off. Running `aq keys mac` fixed it, and
everything worked from then on. That looks exactly like a setting having been
wrong.

**The setting was never wrong.** `aq keys status` said Mac. The file said Mac.
The default with no file at all is Mac. What had actually happened is in the
journal, and it is this:

```
Selecting devices from the following list:
  /dev/input/event16: xremap
  /dev/input/event18: Keyboard K780 Keyboard
  /dev/input/event3 : Razer Razer Cynosa Chroma Pro Keyboard
Selected keyboards automatically since --device options weren't specified:
  /dev/input/event16: xremap
Error: Device or resource busy (os error 16). Another program might have
grabbed the device: 'Keyboard K780 Keyboard'
Error: Device or resource busy (os error 16). Another program might have
grabbed the device: 'Razer Razer Cynosa Chroma Pro Keyboard'
No device was selected, but --watch is waiting for new devices.
```

Read it slowly, because every line of it matters:

1. **A second remapper was already running**, and it had taken hold of both real
   keyboards. Its own invented keyboard — the device literally called `xremap`
   on `event16` — was sitting in the list.
2. **Both of Royce's real keyboards were refused**, one after the other, with
   "Device or resource busy". The remapper ended up holding *nothing*.
3. **It then sat there**. `--watch` waits for keyboards it has *never seen*; it
   does not go back and try again on one it was refused. Ten seconds later the
   other remapper let go and nothing noticed.
4. **The service stayed "active" the whole time.** `systemctl status` was green.
   Every shortcut was dead.

So "running" and "working" were two different questions, and nothing on the
machine could tell them apart. That is why it read as Windows mode: from the
outside, a remapper holding no keyboards and a remapper deliberately doing
nothing are identical.

### Where the second remapper came from

The login screen. GDM draws it from an account called `gdm`, which runs a real
GNOME session of its own, reaches `graphical-session.target` like any other
session, and — because it is the session on screen — is granted the keyboard
permission. The link that switches this service on lives in `/usr/lib`, which
applies to **every** account on the machine, so the login screen was starting a
remapper too and holding the keyboards until it finished going away.

### The five things that changed because of it

1. **The login screen no longer runs this at all.** The service now carries
   `ConditionUser=!@system`, which means "people, not the machine's own
   plumbing". That removes the cause. It is also just correct: Command-Q at a
   password prompt should do nothing.
2. **A failed grab is now a failure**, not a note in a log. The run script reads
   what the remapper prints, and "resource busy" or "No device was selected"
   ends the run.
3. **So systemd tries again**, every two seconds, forever — `Restart=always`
   with the give-up limit switched off. On the bench that would have succeeded
   on about the fifth attempt, ten seconds in, with nobody noticing anything.
4. **The leftover `xremap` device can never be chosen.** The remapper is now
   started with `--ignore=xremap`, so a stray invented keyboard cannot be picked
   as the only device available, whoever left it behind.
5. **`aq keys status` now answers the real question.** It says how many
   keyboards are actually being remapped and what they are called, and shows the
   last thing that went wrong. "Running: yes / Keyboards: none" is now a visible
   state instead of an invisible one.

### How to check it, exactly

```
journalctl --user -u aquarius-keys -b
```

- `remapping 2 keyboard(s): Keyboard K780 Keyboard, Razer …` — working.
- `PROBLEM: another program is holding the keyboard` — the retry is in progress;
  wait five seconds and look again.
- The same PROBLEM line repeating for minutes — something on this machine is
  genuinely holding the keyboard. Find it with `sudo fuser -v /dev/input/event*`.

The friendly version of all of that is `aq keys status`.

### One note about these two keyboards

The Logitech K780 and the Razer Cynosa Chroma Pro are both ordinary PC
keyboards, so **both get the PC swap** — the key beside the space bar becomes
Command. Neither is caught by the Apple exclusion in `mac.yaml`, which only
skips devices reporting Apple's maker numbers (`0x05ac`, `0x004c`) or with
"Apple" or "Magic Keyboard" in the name. That is the intended behaviour for
both, and it is worth knowing so that a future "why did my keyboard not get
remapped" has a place to start.

---

## Game Mode does not get remapped (added 2026-09-19)

In Game Mode there is no desktop — Steam owns the whole screen and a
controller drives it — so there is nothing for Mac-style shortcuts to apply
to, and Aquarius Keys stops as soon as it recognises the gamescope session.
It says one line in the journal (`this is Game Mode, not a desktop`) and does
not try again for the rest of that session.

Before this, on the bench of 2026-09-19, it waited thirty seconds for a
desktop screen that was never coming, started anyway, and took exclusive hold
of four keyboards — including the keyboard interface built into a game
controller. Nothing broke, but a remapper holding a controller while a game is
running is not a place to leave things.

Your keys are exactly as they were the moment you come back to the desktop:
the service starts again with the session.

---

## ⚠️ The restart loop nobody could see — the 2026-09-24 bug

### What was happening

Nothing, on screen. That is what made this one interesting.

Aquarius Keys was starting, stopping, and starting again about **once every
two and a half seconds, day and night**. Over three days on the bench it did
that **60,945 times**. Every one of those restarts made the remapper invent a
fresh virtual keyboard, which the login manager then dutifully registered — so
the machine had created and thrown away tens of thousands of keyboards.

You could not tell. `systemctl --user status aquarius-keys` said **active**.
The journal said *"Mac-style shortcuts are live. Command-C copies."* Your
shortcuts worked. There was nothing to notice, which is why it ran for three
days.

### Why it was doing it

Royce's only keyboard is a **Bluetooth K780, and it disconnects when you leave
it alone.** While it is away, there is genuinely no keyboard on the machine.

The remapper handles that perfectly well on its own. It says one line —

```
No device was selected, but --watch is waiting for new devices.
```

— and then sits there listening, because it was started with `--watch=device`,
which means *"tell me when a keyboard turns up."* When the K780 wakes, it takes
hold of it. Nothing needed doing.

The problem was on our side. Since 2026-09-03 our script treated that line as a
**failure**: it killed the remapper, exited, and let systemd start a brand new
one two seconds later — which found no keyboard either, and so on, forever.

That rule was written for a different problem and for it, it was right. On
2026-09-03 the keyboards *were* there and something else was holding them, and
retrying really was the answer, because the remapper will not go back and try a
keyboard it has already been refused. What went wrong is that **two very
different situations print nearly the same thing**:

| What the remapper means | Is retrying the answer? |
|---|---|
| "The keyboard is there, someone else has it" (`resource busy`) | **Yes** — they let go after a few seconds |
| "There is no keyboard" (`No device was selected`, on its own) | **No** — there is nothing to retry, and it is already waiting |

We were answering both with the same yes.

### What changed

1. **"No keyboard" is now a wait, not a failure.** The service says one plain
   line — *"no keyboard is connected at the moment… the shortcuts switch
   themselves on the moment it comes back"* — and stays running. When the
   keyboard wakes up, it is picked up and you get the usual *"Mac-style
   shortcuts are live"*. No restart, no invented keyboards.

   This was measured before it was written, not assumed: a remapper left
   sitting in exactly that state had a keyboard appear, and grabbed it without
   anybody restarting it.

2. **"Someone else has the keyboard" still fails and still retries.** The
   2026-09-03 fix is untouched. That is the one case where restarting is right.

3. **A brake on the retries themselves.** Even now the loop is fixed, two
   seconds apart forever was a bad shape for anything that cannot fix itself.
   Retries now spread out — roughly 2s, 5s, 11s, 20s, 35s, and so on up to one
   every five minutes. The early ones stay close together on purpose, because
   that is the case this must not spoil: a keyboard that is busy at login
   clears in about ten seconds, and it still recovers in about ten seconds. It
   never gives up, and it goes straight back to two seconds once something
   works.

   So the worst any future bug of this shape can do is twelve restarts an hour
   instead of fourteen hundred.

### How to check it

```bash
systemctl --user show aquarius-keys.service -p NRestarts
```

On a machine that has been up for a while this should be a **small** number —
single or double digits, from the ordinary scramble at login. Thousands means
something is looping, and the journal will say what:

```bash
journalctl --user -u aquarius-keys -b | grep -E "PROBLEM|no keyboard is connected"
```

*"no keyboard is connected"* on its own is **not** a problem. It means what it
says: plug a keyboard in, or wake the Bluetooth one, and it will carry on.

---

## The Aquarius Session (labwc) — gap now closed

**On GNOME — which is what AquariusOS boots into today — everything above
works.** GNOME already listens for Super-Tab and Super-` and does exactly the
Mac thing with them.

labwc, the compositor behind the Aquarius Session, put window switching on
Alt-Tab only, so **Command-Tab did nothing there** — the same keystroke working
on one AquariusOS desktop and not the other.

**Fixed 2026-09-03** in the `aquarius-shell` repository, first with labwc's own
`NextWindow` and `PreviousWindow` actions, and then **replaced on 2026-09-06 by
the Aquarius app switcher**, which is the shell's own panel:

```xml
<!-- session/labwc/rc.xml, in the <keyboard> block -->
<keybind key="W-Tab">
  <action name="Execute" command="qs ipc call switcher next" />
</keybind>
<keybind key="W-S-Tab">
  <action name="Execute" command="qs ipc call switcher prev" />
</keybind>
<keybind key="W-grave">
  <action name="Execute" command="qs ipc call switcher cycle" />
</keybind>
<keybind key="A-Tab">
  <action name="Execute" command="qs ipc call switcher next" />
</keybind>
<keybind key="A-S-Tab">
  <action name="Execute" command="qs ipc call switcher prev" />
</keybind>
```

Holding Command and tapping Tab now puts a panel in the middle of the screen —
the dock's own slab, with one big icon per application — and letting go of
Command takes you to the one you stopped on. `Command-\`` walks a single app's
windows with no panel at all.

**Both modifiers are bound at once, and that is the point.** In Mac style the
key beside the space bar sends Super, so Command-Tab arrives as `W-Tab`; in
Windows style nothing is swapped and Alt-Tab arrives as `A-Tab`. Binding both
means `aq keys mac` and `aq keys windows` never rebind anything. What changes is
what the panel LISTS — applications in Mac style, windows in Windows style — and
the shell reads that from `~/.config/aquarius/keys.conf` itself, live.

The full write-up, including the genuinely hard part (how the shell knows you
let go of the modifier, and the two approaches that were tried first), is in the
`aquarius-shell` repository at `docs/app-switcher.md`.

The second change, in the same commit:

```bash
# session/labwc/autostart, BEFORE the line that starts labwc-session.target
dbus-update-activation-environment --systemd --all
```

Without it, services that start with the graphical session — ours, and the
portals — do not inherit `WAYLAND_DISPLAY` or `XDG_CURRENT_DESKTOP` from the
session.

Worth being precise about what that fixed and where. **AquariusOS was never
broken by it**: this image ships its own copies of the session files (the shell
repo's `session/` folder is not installed), and both halves already pushed the
environment across — `/usr/bin/aquarius-session` sends `XDG_CURRENT_DESKTOP`
before labwc starts, and the image's `labwc/autostart` sends `WAYLAND_DISPLAY`
once labwc has made one. So this was a real fix for a session run straight from
a clone of the shell repo, and a consistency fix for us: the two copies now
describe the same session.

`/usr/libexec/aquarius-keys-run` still asks its three questions rather than
trusting one variable, because a service that has to run on a desktop nobody has
written yet should degrade to a sensible guess.

---

## How the permission works

To do its job the remapper has to read your keyboard directly and invent a
keyboard of its own. Linux normally reserves both for the administrator. Running
a program that sees every key you type as the administrator, forever, is exactly
the thing not to do — so AquariusOS grants the permission a narrower way.

The usual advice, including xremap's own, is to put your account in a group
called `input`. That works, and the permission is then **permanent**: that
account can read the keyboard whether it is logged in or not, from an SSH
connection, while the screen is locked.

AquariusOS uses **`uaccess`** instead — systemd's own mechanism for "give this to
whoever is physically logged in at this screen, right now". It is the same
mechanism that already hands you your webcam, your microphone and your graphics
card. The permission appears at login and **disappears at logout**, nobody is
added to any group, and an SSH connection never gets it at all.

The rule is one file: `/usr/lib/udev/rules.d/70-aquarius-input.rules`, and it is
commented at length.

**If it ever does not work** — the sign is `aq keys status` saying it is not
running, and the log saying it cannot write to `/dev/uinput` — the fallback is
the group, and the image is built so that it works with no other change:

```
sudo usermod -aG input $USER
```

then log out and back in.

---

## How the pieces fit together

| Piece | Where it lives | What it does |
| --- | --- | --- |
| The remapper | `/usr/bin/xremap-wlroots`, `/usr/bin/xremap-gnome` | Reads your keyboard, types the replacements. Two copies because no one program can ask both desktops which window is focused. |
| The rules | `/usr/share/aquarius/keys/mac.yaml`, `windows.yaml` | Which key becomes which. Read-only; edit in this repository and rebuild. |
| Your choice | `~/.config/aquarius/keys.conf` | One line: `mode=mac` or `mode=windows`. Missing means Mac. |
| The starter | `/usr/libexec/aquarius-keys-run` | Reads your choice, picks the right remapper for the desktop you logged into, starts it. |
| The service | `/usr/lib/systemd/user/aquarius-keys.service` | Starts the starter when you log in, stops it when you log out. |
| The switch | `/usr/bin/aq` | `aq keys mac|windows|status`. |
| The permission | `/usr/lib/udev/rules.d/70-aquarius-input.rules` | Lets it run as you instead of as the administrator. |
| The GNOME add-on | `/usr/share/gnome-shell/extensions/xremap@k0kubun.com` | Tells the remapper which app is focused, on GNOME only. |

It is built by `build_files/74-xremap-build.sh` (compiles the remapper in a
throwaway container) and `build_files/75-aquarius-keys.sh` (installs it and
checks the whole thing).

---

## Where the software comes from

**xremap**, by Takashi Kokubun. MIT licensed, written in Rust, and not packaged
by Fedora — so AquariusOS compiles it, at one pinned version, in a container
that is thrown away afterwards. Version and commit id are in the `Containerfile`
next to every other version this project pins.

**Toshy** is the project that proved this whole idea works on Linux, and its
behaviour is what these rules are modelled on — the keyboard detection, the
terminal exception, the shape of the shortcut table. It is licensed GPL-3, which
is incompatible with this repository's licence, so **not one line of it was
copied**. It was read the way you read a specification. Every rule here was
written from scratch.

---

## Still to come

- **A first-boot question.** Phase 3's welcome screen gets one more step: *"How
  should keyboard shortcuts work?"*, with Mac pre-selected and a live example
  underneath. Until then the default is Mac and this page is the switch.
- **A toggle in Quick Settings**, so it is a click rather than a command. That
  is work in the `aquarius-shell` repository.
- ~~**Command-Tab in the Aquarius Session.**~~ Done, 2026-09-06 — and better
  than proposed: it opens the Aquarius app switcher rather than labwc's list of
  window titles. See the section above.
