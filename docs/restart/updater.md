# Check for Update — how AquariusOS updates itself

*Updated 2026-10-18.*

## GNOME Software is the combined update interface

Open **Software → Updates** for AquariusOS image updates, Flatpak applications,
and supported device firmware. Install the updates and restart when requested.
The system still updates as a complete published AquariusOS image; newer Fedora
RPMs do not become independent host updates. Homebrew, manually installed apps,
and application-specific updaters remain separate.

The image now includes `gnome-software-rpm-ostree`. The final build step removes
GNOME Software's DNF5 and PackageKit plugins, which attempt unsupported writes to
the read-only host. This replaces the September decision to remove the image
backend. Authentication uses the existing system policy; no password-free
polkit rule has been added. The previous reports of background authentication
prompts remain a regression to check on a built image.

On the bench, the plugin was first installed as a local layer. After the
2026-10-18 reboot, the layer was active and `rpm-ostree upgrade --check` reported
no updates. GNOME Software was running with `dnf5,packagekit` blocked through
user service and launcher overrides. An actual new-image upgrade through the
GUI has not yet been verified. These user overrides are redundant once the
image-level backend removal ships, but are safe to retain.

For that locally layered installation, use GNOME Software or
`rpm-ostree upgrade`; direct `bootc upgrade` rejects local package layers.
Shipping the plugin in the base image avoids requiring this layer on new
installations. Do not remove the bench layer until an image containing the
plugin is deployed and its presence is verified.

The existing **Check for Update** tool described below remains a bootc-based
alternative for deployments without local layers. Its password-free checking
behavior is specific to that tool, not a promise about GNOME Software.

## Existing AquariusOS Check for Update tool

---

## The one-paragraph version

AquariusOS updates as **one whole sealed thing**, not as hundreds of little
pieces. Pick **Check for Update** from the Aquarius logo menu (or type
`aq update check` in a terminal) and a small window tells you which version you
have and whether there is a newer one. **Checking never asks for a password.**
If there is an update, one button installs it, and *that* asks for your password
once. Then you restart when you feel like it. The old version stays on the disk,
so if a new one ever misbehaves you pick the previous one from the boot menu.

---

## The two halves, and which one costs you a password

| | Checking | Updating |
| --- | --- | --- |
| What it does | Reads two things and compares them | Downloads and writes the new system |
| Password? | **No. Never.** | **Yes — once.** |
| How long | A second or two | A few minutes |
| Changes anything? | No | Yes, but not until you restart |

That split is the whole design. Looking is free; changing your computer asks
permission. A window that made you type a password just to *look* would be a
window nobody opens.

---

## What "checking" actually does

Your computer is running one specific sealed image, and that image has a
fingerprint — a long unique code that belongs to that exact build and no other.
So the check is two ordinary questions:

1. **What am I running?** The system is asked which image it booted and what its
   fingerprint is. Any account is allowed to ask; nothing is downloaded.
2. **What is published?** The place the image comes from is asked for the
   fingerprint of the newest build, and its version label.

Two fingerprints the same → you are up to date. Different → there is an update,
and the window can tell you which version is on offer.

Comparing fingerprints rather than dates or names matters: a name can be reused,
a date can be wrong, but two builds with the same fingerprint are the same
build. It is the only comparison that cannot quietly lie to you.

---

## The five things it can say

| It says | It means | What to do |
| --- | --- | --- |
| **You're up to date** | Your fingerprint and the published one match. | Nothing. |
| **An update is available** | They differ. It shows the version you have and the one on offer. | Press **Update** (one password), then restart when convenient. |
| **An update is ready** | A newer version is already downloaded and waiting. | **Restart** to finish. No password, no download. |
| **Couldn't check** | The update server could not be reached — usually the internet is off or a network is blocking it. | Reconnect and choose **Check again**. |
| **Couldn't confirm the update status** | Something about the check itself could not be read. | Try again later, or just press Update — it is always safe. |

⚠️ **The last two are deliberately different sentences.** Only a genuine network
failure is ever called an internet problem. Anything else the check cannot read
says so honestly. An unreadable check is **never** reported as "you're up to
date" — a machine silently sitting on an old version because a check failed
quietly is worse than a machine that admits it does not know.

### Why that rule is written down here

On 13 September 2026 the bench found the check telling an online machine that
its internet was down (finding U1). The check was running a command that quietly
refuses to run unless you are the administrator, and the refusal was being read
as "could not reach the server". The fix was both halves of the rule above:
check without ever needing to be the administrator, and never turn a
"you're not allowed" into a "your internet is broken".

---

## Doing the update

Press **Update**. One password prompt appears — the standard system one — and
then the download and install run with their full text visible under
**Details** if you want to watch. Nothing about your running computer changes
while it works; the new version is prepared beside the old one.

When it finishes the window says **Update ready** and offers **Restart now** or
**Later**. Later is a real option: you can keep working for days. The new
version takes effect the next time the machine starts.

In a terminal the same two halves are:

```
aq update check      # no password
aq update apply      # one password, then: sudo systemctl reboot
```

---

## If something goes wrong after an update

Restart, and at the boot menu pick the previous entry. The old version was never
deleted. Your files, settings and home folder are untouched by any of this —
updates replace the system, not your work.

---

## See what changed before you restart

*Added 2026-12-18.*

### What it does

When an update has been downloaded — by GNOME Software, by **Check for
Update**, or by `aq update apply` — it waits on the disk and only takes over
when you restart. **What's New in AquariusOS** shows you what is in it *before*
you restart:

* the version you have now, an arrow, and the version you will restart into;
* the list of changes made since the version you have now (newest first, each
  with its date and its change number, like `#45`);
* which programs inside the system changed: how many were updated, added or
  removed, and a line for each of the ones worth knowing about — the Linux
  kernel, the graphics drivers (Mesa, and NVIDIA on the NVIDIA image), GNOME
  Shell, Mutter, FFmpeg, PipeWire and Flatpak;
* two buttons: **Restart now** and **Later**.

If nothing is waiting, it says **"You're up to date — here's what's in this
version"** and shows the recent changes in the version you are using.

**Looking never asks for a password.** It only reads.

### How to use it, click by click

**When a notification appears:**

1. A notification slides in at the top of the screen: **"Update ready — see
   what's new"**. (It comes at most once for each update, a few minutes after
   the update finishes downloading.)
2. Click **See what's new** on the notification. If you missed it, click the
   clock at the top of the screen — it stays in the list there, and its button
   works, for an hour. After that, open What's New from the apps (below).
3. Read the window. Scroll down for the list of programs that changed.
4. Click **Restart now** to finish the update straight away, or **Later** to
   carry on working. Later is a real option: the update simply waits, and
   applies the next time the computer restarts for any reason.

**Any time, from the apps:**

1. Press the **Super** key (the one with the Windows or Command symbol) to see
   your apps.
2. Type **What's New** and press **Enter**.

**From Check for Update:** when it says **Update ready**, there is a **See
what's new** button under **Restart now**.

**In a terminal:** `aq update notes` opens the window;
`aq update notes --print` prints the same thing as text.

### Where the list comes from

Every AquariusOS image carries a small file,
`/usr/share/aquarius/release-notes.json` (and a readable copy beside it,
`release-notes.md`), written when the image is built. It holds the image's
version, the exact change it was built from, and the titles of the last ~40
changes. The window reads that file from **inside the waiting update** and
lists only the entries newer than the version you have.

Three honest messages you may see instead of a list:

| It says | It means |
| --- | --- |
| **No AquariusOS changes — this update refreshes the programs underneath** | The update was built from the same AquariusOS change as yours; only Fedora's packages inside it are newer. The program list below still shows those. |
| **Recent changes (your current version has no notes, so some may already be on your computer)** | You are on a version from before What's New existed (before 18 December 2026). After this update it will be exact. |
| **Notes unavailable** | That image was built on a computer without the project's history (for example a local test build). Nothing is wrong with it. |

### How to turn the notification off (and back on)

The window itself is never in the way — it only opens when you open it. To stop
the **notification**:

```
systemctl --user mask aquarius-update-notes.timer
```

To turn it back on:

```
systemctl --user unmask aquarius-update-notes.timer
```

(`disable` will not work — the switch is part of the operating system, so an
update would put it back. `mask` is the off switch that sticks.)

### Bench list — check after updating to an image that has this

1. Press **Super**, type **What's New**, press **Enter**. The window opens and
   says **"You're up to date — here's what's in this version"**, with your
   version and a list of recent changes (not "Notes unavailable").
2. In a terminal, run `cat /usr/share/aquarius/release-notes.md` — it starts
   with `# What's new in AquariusOS` and lists changes with dates.
3. When the next update downloads (GNOME Software → Updates → Download, or
   `aq update apply`), wait up to ~20 minutes: **one** "Update ready — see
   what's new" notification appears. Click **See what's new**.
4. The window shows *your version → the new version*, only the changes newer
   than yours, and a **Programs inside the system** section with counts (and a
   **Linux kernel** line if the kernel changed). No password was asked for at
   any point.
5. Click **Later**. Wait another 20+ minutes: **no second notification** for
   the same update.
6. Open **Check for Update** from the Aquarius logo menu: on **Update ready**
   there is a **See what's new** button that opens the same window. Then
   **Restart now** and confirm the new version boots.

### Troubleshooting

* **No notification ever came.** Run `systemctl --user status
  aquarius-update-notes.timer` — it should say `active (waiting)`. If it says
  `masked`, unmask it (above). Run `aq update notes --print`: if it says
  "Update ready", the update is there and the notification was already shown
  once (it is never repeated — see the clock's notification list).
* **"The detailed list of changed programs is not available."** The system
  would not answer the package comparison. The change list above it is still
  right. The **Details** section at the bottom of the window shows the exact
  question and answer.
* **The window says "What's in this version" instead of "Update ready", but
  GNOME Software says an update is waiting.** Open **Details** at the bottom of
  the window and send Claude what it says.

---

## For whoever maintains this

* The window and the terminal are **one program**:
  `system_files/usr/libexec/aquarius-updater`. It draws a window, and it also
  runs headless for `aq update check` / `aq update apply` and for the build's
  `--dry-run` rehearsal.
* The decision lives in three pure functions — `parse_local`,
  `parse_published`, `decide` — that take the two answers as text and return one
  of five states (`up-to-date`, `available`, `restart-required`, `offline`,
  `unknown`). They touch nothing, so `tests/test-updater.py` can prove the
  wording rule above with canned answers and no system underneath.
* Applying is unchanged and stays unchanged: `pkexec bootc upgrade`, one prompt.
* Step `build_files/77-updater.sh` checks all of it in the image and runs the
  test there.
* **What's New** (2026-12-18) is `system_files/usr/libexec/aquarius-update-notes`
  (window, `--print`, `--notify`, `--dry-run`), its menu entry
  `aquarius-update-notes.desktop`, and the user timer/service
  `aquarius-update-notes.{timer,service}` (every 20 minutes; remembers the
  announced update's checksum in `~/.local/state/aquarius/update-notes-announced`).
  The notes are made on the build machine by `build_files/release-notes-source.py`
  (`git log --first-parent`, merge commits shown by their pull-request title),
  passed by `just build` as the build setting `AQ_RELEASE_NOTES`, and written and
  read back by `build_files/77-update-notes.sh`. CI checks out 60 commits so the
  list is full. The waiting version's notes are read from
  `/ostree/deploy/<osname>/deploy/<checksum>.<serial>/usr/share/aquarius/release-notes.json`
  (falling back to `ostree cat`); programs from `rpm-ostree db diff --format=json`.
  Tests: `tests/test-update-notes.py` with the `rpm-ostree-*.fixture` files.
* Nothing a person reads may name another Linux or the tools underneath. Those
  names belong only in the collapsed **Details** log.
