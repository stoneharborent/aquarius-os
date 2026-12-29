# AquariusOS on a Mac

Started 2026-12-23. This is about Macs with Apple's own chips (M1 and later, and
the MacBook Neo). Older Intel Macs are ordinary PCs to AquariusOS.

> **For testing only.** The Mac image has run on one real Mac since 25 December
> 2026, the bench MacBook Neo: Wi-Fi, sound, trackpad and lid all work there, and it
> has taken several updates since.

## The short version

- There is a fourth image, `aquarius-os-mac`. It is the same AquariusOS desktop
  with different parts underneath.
- Those parts come from [Aurora Silicon](https://aurorasilicon.org), the project
  that made Linux run on these Macs. We use their packages unchanged.
- The first Mac to try is the **MacBook Neo**. The **Mac mini M5 Pro** has to
  wait: on 23 December 2026 Aurora said not to install on it yet.
- macOS stays on the Mac, beside AquariusOS.

## What is different from the PC images

| Part | PC images | Mac image |
|---|---|---|
| Recipe | `Containerfile` | `Containerfile.mac` |
| Kernel | Fedora's | Aurora's, `kernel-aurora` |
| Graphics | Fedora's Mesa, or NVIDIA | Aurora's Mesa |
| Wi-Fi firmware | in the image | read from the Mac itself (see below) |
| Built on | GitHub's Intel computers | GitHub's ARM computers |
| Published | yes | a test version only, `:45-testing` |

Everything else runs the same build scripts. A change to the desktop reaches the
Mac by itself, and `tests/check-mac-recipe.sh` fails if a new step is added to
one recipe and forgotten in the other.

## What a Mac does without, for now

| Missing | Why |
|---|---|
| DaVinci Resolve | Blackmagic makes no version for ARM Linux |
| Aquarius Writer and Aquarius Editor | our own Linux versions are Intel/AMD only so far |
| OBS Studio and Blender | Flathub only has them for Intel and AMD. Fedora's own packages may fill the gap |
| Decky and the Gaming shelf | Decky is only made for Intel and AMD; the shelf's apps have not been checked. Steam and Game Mode are here, see [below](#steam-and-game-mode) |
| The virtual camera | its kernel part is only made for PC kernels |

`aq resolve`, `aq decky` and `aq handheld` say they are not available
on a Mac.

## Steam and Game Mode

**Not tried on a real Mac yet.** The test steps are in
[Testing Steam and Game Mode](#testing-steam-and-game-mode).

- **Steam** is Valve's own Steam for ARM computers, started by a small package
  from Aurora. The first time you open it, it downloads Valve's part and the
  part that runs Windows games (about 620 MB, and about 2 GB on the disk).
- **Games made for PCs** run through a translator (FEX and Aurora's Proton). Many
  work, some don't. Games whose anti-cheat refuses Linux will not work.
- **Game Mode** gives the whole screen to Steam, as on a Steam Deck. It closes
  your desktop and asks first. The Mac still starts at the login screen, unless
  you type `aq game boot on`.
- **Open Steam on the desktop once before Game Mode.** Game Mode says so if you
  haven't.
- **No Steam Machine set-up.** Steam would show SteamOS's first steps (language,
  network, update) the first time. We mark them as done before Game Mode starts.
- **The Steam logo at the start.** Steam plays `steam_os_startup.webm` there,
  which says "SteamOS". The same program copies Steam's own Big Picture film
  into `config/uioverrides/movies` under that name, on the Mac itself: no Valve
  film is in the image.
- **The name under the volume slider.** Steam showed the speakers' internal name
  there, `sgv2.voicing.j700` on a MacBook Neo. We give them the short name
  "Speakers" (`60-miracleos-speaker-name.conf`). Aurora's speaker protection
  finds them by the internal name, so that one must never change.
- **The arrow** is half as big as Aurora makes it, about the size it has on the
  desktop. The number is in `aquarius-mac-gamescope`.
- **Switch to Desktop** goes back to the desktop you came from, GNOME or
  MiracleOS. In the first version it got stuck on the MacBook Neo: our program
  thought it was called from the desktop, so it did not close Game Mode.
- **Miracle Games** is a small window with the games you installed in Steam. It
  is Aurora's "Aurora Play" with our name and icon.
- **Miracle Proton** is the tool that runs Windows games. You see its name in
  Steam, under Settings, Compatibility. It is Aurora's Proton with our name, and
  Steam picks it by itself.
- **Games are not in the hourly snapshots** of your files, so a game you delete
  frees its room at once. Saved games are in them, with a few exceptions. See
  [Steam games on a Mac](snapshots.md#steam-games-on-a-mac).
- Missing: Decky, and the Gaming shelf (Heroic, Lutris, ProtonUp-Qt and
  Protontricks).

Game Mode has its own Gamescope. A Mac's graphics chip and its screen are two
separate devices, and the ordinary Gamescope looks for the screen on the
graphics chip. Ours has two changes from Aurora, in `mac_files/patches/gamescope`.

### If Game Mode stays black

Wait one minute. If nothing appears, hold the power button until the Mac turns
off, and turn it on again. It starts at the login screen, as always. Then open
Terminal and copy what this says:

```
journalctl --user -b -1 -u 'gamescope-session-plus@steam' --no-pager | tail -n 80
```

## Gamescope in a window

You can also run one game in a window with its own private screen. The game uses
a small, fast picture size while the Mac's screen stays sharp. This is Fedora's
ordinary Gamescope.

```
gamescope -w 1280 -h 800 -W 1920 -H 1200 -- vkcube
```

A window with a turning cube should open. Close the window to stop. The small
letters are the size the game sees, the capital letters the size of the window.
Add `-f` before the `--` for full screen.

## What a Mac has that a PC does not

None of these has been tried on a real Mac with AquariusOS yet. The steps for
that are in [Testing Touch ID, ProRes and dictation](#testing-touch-id-prores-and-dictation).

### Touch ID

| Where | What works |
|---|---|
| The lock screen | your finger or your password |
| `sudo`, and windows that ask for an administrator | your finger or your password |
| The first login after a restart | your password only, as on macOS |

**Your password always works.** Nothing here can lock you out if Touch ID fails.
After too many wrong tries, or a restart, the Mac wants the password once before
it accepts a finger again.

The Touch ID key is also the power button. Touch it, don't press it: a short
press puts the Mac to sleep.

Some MacBook Neos were sold without Touch ID. On those, nothing changes.

The reader needs two small files that belong to this one Mac. Aurora's tool makes
them from the Mac's own factory data at the first start, and AquariusOS keeps
them in `/var/lib/aquarius-touchid`. They are never in the image.

Fingers you added in Aurora's Fedora do not come along to AquariusOS. Add them
again.

### The ProRes engine

```
aquarius-prores "my clip.mov"
```

This makes `my clip ProRes HQ.mov` next to the original. Put `--type proxy`,
`--type lt` or `--type 422` before the name for a smaller file. The original is
never changed, and a file that already exists is never replaced. If the engine
can't do a clip, the processor does it, and the program says so.

`aq codecs` says whether the engine works on this Mac.

The ordinary `ffmpeg` still uses the processor for ProRes. Aurora's `ffmpeg` can
use the engine but lacks the full H.264 and H.265 makers, so it sits beside ours
in `/usr/lib/aquarius/prores` (`build_files/87-mac-prores.sh`).

### Dictation

1. Click where the words should go.
2. Press **Control-Command-D** and speak, for up to five minutes.
3. Press **Control-Command-D** again. The words are typed where the cursor is.

The Mac's Neural Engine turns the sound into text. **Nothing leaves the Mac**,
and the sound is not saved. It understands English only.

The first time, GNOME asks whether it may control the keyboard. Say yes, and it
remembers. If you say no, or typing fails for another reason, the words go to
the clipboard and you can paste them with Command-V.

To stop without typing anything: `aquarius-dictate --cancel`. To use another
shortcut: **Settings → Keyboard → View and Customize Shortcuts → Custom
Shortcuts**.

The speech model is made for the Neural Engine in the MacBook Neo and the M5
Macs. On an M4 Mac dictation will say that it can't start.

## Apple's firmware

The Wi-Fi chip needs a small program that belongs to Apple. We are not allowed
to give it away, so it is **not** in the image. Aurora's installer copies it out
of the Mac's own macOS, and AquariusOS reads it from there at every start.

## A graphics card in a box (eGPU)

Needs a Mac with **Thunderbolt**. The MacBook Neo has none, so it can never use
one.

| Card | In this image |
|---|---|
| AMD | driver, firmware and Vulkan are here. Never tried on one of our Macs |
| NVIDIA | in a version of its own, `aquarius-os-mac-nvidia`. It is built and checked, but not published, and never tried on a Mac |

Until Aurora says otherwise: **shut the Mac down before you plug the card in or
out, and don't let the Mac sleep while it is attached.** Both can hang it.

### The NVIDIA version

It is the same AquariusOS plus NVIDIA's driver. Without a card it should behave
like the ordinary one, using the Mac's own graphics.

- **The driver is compiled while the image is built** (`12-mac-nvidia-build.sh`),
  because nobody publishes one for Aurora's kernel, and an AquariusOS system
  can't compile its own.
- **It moves with Aurora.** Each build uses the newest kernel and the driver
  version Aurora tested. When Aurora moves to a new driver, the build stops until
  somebody adds NVIDIA's fingerprint for it to `60-mac-nvidia.sh`.
- **Programs only use the card while a screen is plugged into it.** That is how
  Aurora's `aurora-nvidia-egpu` decides.
- **The driver isn't signed.** That is fine as the Mac starts today. If Secure
  Boot is ever switched on in the Mac's start-up program, Linux will refuse the
  driver.
- Apps from Flathub don't get the card yet. They need their own copy of the
  driver.

To see whether it works, with the card and a screen plugged in before the Mac
starts:

```
nvidia-smi
```

It should show the name of the card. If it doesn't, copy what these say:

```
boltctl
sudo journalctl -b -k --no-pager | grep -iE 'nvidia|NVRM|thunderbolt|pcie'
```

## The one thing to understand: the start-up file

A PC finds its own way to Linux. A Mac needs help from a file on a small
start-up partition. That file holds a **map of the hardware**.

- An AquariusOS update replaces the system. It does **not** replace that file.
- An older map works with a newer system as long as both have the same number,
  called the "DT ABI". That is Aurora's promise.
- If an update ever needs a higher number, the file must be refreshed **before**
  restarting.

So the Mac checks this at every start. To see the answer yourself:

```
sudo /usr/libexec/aquarius-boot-map
```

| It says | What to do |
|---|---|
| matches this version exactly | nothing |
| is from another version, and works | nothing |
| **DO NOT RESTART YET** | don't restart, and ask for help |
| could not compare | copy the message and ask |

The check **only looks**. It opens the partition read-only.

⚠️ Refreshing the file is not automatic yet. A wrong file could stop the Mac's
Linux side from starting, so that part gets written and tested on a real Mac
first. Aurora's own updater is switched off in this image for the same reason
(`/etc/sysconfig/update-aura`).

### Updating by hand

Fedora's automatic updater is switched off on a Mac. It would restart the Mac
by itself, without looking at the start-up file. To update:

1. Download the new version. This does not restart anything:

   ```
   sudo bootc upgrade
   ```

2. Check the start-up file, and read the table above:

   ```
   sudo /usr/libexec/aquarius-boot-map
   ```

3. Restart, unless it says **DO NOT RESTART YET**.

## The MiracleOS desktop, a second choice at the login screen

The Mac image has two desktops. The gear at the login screen, under the password,
offers **GNOME** and **MiracleOS**. GNOME stays the one that starts until somebody
picks the other.

- MiracleOS is our own desktop, from the repository
  [aquarius-shell](https://github.com/stoneharborent/aquarius-shell). GNOME's
  engine still runs underneath, and draws nothing itself.
- The two keep their settings apart. MiracleOS starts with what you set in GNOME,
  and what you change in MiracleOS stays there.
- If our desktop falls, it starts again by itself. After five falls in a minute it
  asks whether to try again or to log out, and then you can pick GNOME.
- [Miracle Drive](drive.md) is part of it. You sign in to it in Files.
- Which version is in the image: `AQUARIUS_SHELL_COMMIT` at the top of
  `Containerfile.mac`. What goes where: `session/miracleos/install.sh` over there.

### The test version

Until it is ready, it is published under a tag of its own, `:miracle-testing`, from
the branch `feat/f45-mac-miracle-desktop`. A Mac only gets it when somebody
switches to it by hand:

1. Keep today's version, so that you can always go back to it:

   ```
   sudo ostree admin pin 0
   ```

2. Switch. It downloads about 10 GB and restarts nothing:

   ```
   sudo bootc switch ghcr.io/stoneharborent/aquarius-os-mac:miracle-testing
   ```

3. Check the start-up file, as with every update, and restart unless it says
   **DO NOT RESTART YET**:

   ```
   sudo /usr/libexec/aquarius-boot-map
   ```

To go back, `sudo bootc rollback` and restart. That brings back the whole system as
it was. Files in your home folder stay as they are now.

`tests/rehearse-mac-switch.sh` does all of this on a pretend disk before anything is
published, both ways.

## From Aurora's Fedora to AquariusOS

Aurora's Mac app installs Fedora, which is made of packages. AquariusOS is one
whole image, so the ordinary switching command does not work between them.
A program inside the image, `aquarius-mac-convert`, makes the step once. After
that the Mac updates like any other AquariusOS computer.

| Comes along | Does not come along |
|---|---|
| your account and password | programs you installed with `dnf` |
| your home folder and everything in it | settings you changed in `/etc` |
| saved Wi-Fi networks | paired Bluetooth devices |
| computer name, language, keyboard, time zone | Fedora itself, and what you keep in its `/var` or `/opt`, such as virtual machines |

macOS is on another part of the disk and is not touched.

⚠️ **There is no way back to Fedora.** To get Fedora back you would install it
again with Aurora's Mac app, from macOS. Back up anything in the Fedora home
folder that you care about first.

### The steps

The image comes from `ghcr.io/stoneharborent/aquarius-os-mac:45-testing`. It
goes online the first time the `fedora-45` branch builds with this in it. Before
that, the download in step 3 fails and nothing on the Mac changes.

1. **Install Aurora's Fedora** with their Mac app: Fedora GNOME, encryption off,
   at least 100 GB. Finish its setup, with the account name and password you
   want to keep, and connect to Wi-Fi.
2. **Update Fedora and restart.** Open Terminal and type:

   ```
   sudo dnf upgrade --refresh
   ```

3. **Plug in the charger.** Then ask whether the Mac is ready. This only looks,
   and changes nothing. The first time it downloads more than 10 GB:

   ```
   sudo podman run --rm --privileged --pid=host --security-opt label=type:unconfined_t -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v /:/target ghcr.io/stoneharborent/aquarius-os-mac:45-testing /usr/libexec/aquarius-mac-convert --check
   ```

4. **Read the answer.** Every line should say `OK`, and the last one should say
   *This Mac is ready.* If a line says `NO`, stop and ask for help.
5. **Convert.** The same command, with `--go` at the end in place of `--check`.
   It takes several minutes.
6. **Read the answer again.** Only if the last line says *Done. Restart the Mac,
   and AquariusOS starts.* do you restart. If it says **DO NOT RESTART**, leave
   the Mac on and ask for help.

### If it doesn't start afterwards

macOS still does. Shut the Mac down, hold the power button until the start
options appear, and choose macOS. From there, Aurora's Mac app can install
Fedora again.

### How this was tested

`tests/rehearse-mac-convert.sh` runs in GitHub on every change. It makes a
pretend disk laid out like Aurora's, converts it, and starts the result in a
virtual computer. There it checks the login screen, the password, the home
folder and the Wi-Fi settings.

It cannot test Apple's hardware. It also uses a sister command
(`bootc install to-filesystem`) for the copy, because the real one
(`to-existing-root`) only works on a computer that is running the old system.

## Room on the disk

MiracleOS makes room by itself. Ten minutes after each start, `aquarius-mac-tidy`
looks whether there is something to do:

| What it does | How often | Room it makes |
|---|---|---|
| clears away the Fedora this Mac ran before, and what that downloaded | once | 10 GB |
| squeezes MiracleOS, the version you can go back to, and your apps | once for each new version and app | 7 GB, and more for your apps |
| hands back what the disk kept in reserve for its own lists | whenever it did one of the other two | up to a few GB |

Measured on a copy of the MacBook Neo's disk, which went from 74 GB free to 92 GB.
All 109,038 files of both versions were the same afterwards. The Neo itself was the
first real Mac to do it, on 27 December 2026.
Your files, your apps and the version you can go back to stay. To do it now, or to
see that there is nothing left to do:

```
sudo /usr/libexec/aquarius-mac-tidy
```

### Giving up the way back

The version you can go back to takes about 1 GB, because the two share most of
their files. So this is rarely worth it. Afterwards `sudo bootc rollback` has nothing
to go back to, until the next update. Only do this when the version you run has
worked well for some days.

1. Look at the list. The version you run has a dot in front, and should be number 0,
   the first one. The one to give up is number 1.

   ```
   sudo ostree admin status
   ```

2. Give it up. If the first line says it wasn't pinned, that is fine:

   ```
   sudo ostree admin pin --unpin 1
   sudo ostree admin undeploy 1
   sudo bootc internals cleanup
   ```

## What has to happen before anybody installs this

1. **Put Aurora's own Fedora on the MacBook Neo**, and see that it works there.
   Done: Royce reported on 25 December 2026 that everything works.
2. **Publish the test image**, so that the Neo can download it. GitHub makes a
   new package private, so the first time Royce also opens it on GitHub and
   picks **Package settings → Danger Zone → Change visibility → Public**.
3. **Convert the Neo**, with the steps above.
4. **Try an update, then go back.** Going back must work with the start-up file
   as it is.
5. **Write the refresh** for the start-up file, with a backup and a way back.

## Testing Touch ID, ProRes and dictation

On the MacBook Neo, after it runs a version of AquariusOS that has them.

### Touch ID

1. Restart, log in with your password, and wait one minute.
2. Open Terminal and type `systemctl status aurora-sep-ready`. Look for a line
   that says Touch ID is ready.
3. Open **Settings → System → Users**, choose **Fingerprint Login**, and add a
   finger.
4. Lock the screen with Control-Command-Q. Unlock it with your finger. Lock it
   again, and unlock it with your **password**.
5. In Terminal type `sudo true` and use your finger. Open a new Terminal window,
   type it again, and use your **password**.
6. Touch with a finger you did not add until it stops asking. Your password must
   still work, and after it your finger must work again.
7. Restart. The first login must want the password. Then try step 4 again.
8. Start macOS once, and check that Touch ID still works there.

If step 2 doesn't say ready, type these two and copy what they say:

```
sudo aurora-xart status
journalctl -b -u aurora-touchid-setup -u aurora-sep -u aurora-sep-ready --no-pager
```

⚠️ Don't type `aurora-touchid-setup` by itself. It would try to save where
nobody can write. To run it again: `sudo systemctl start aurora-touchid-setup`.

### ProRes

1. Type `aquarius-prores --check`. It should say the engine works.
2. Convert a copy of a real camera clip, a minute or longer:
   `aquarius-prores "clip.mov"`.
3. Convert it again with `--processor --type 422`, and compare the time.
4. Play the new file from start to end. Look at the colours beside the original.
5. Open it in Final Cut Pro on another Mac.

Don't delete an original because a ProRes copy of it exists until step 4 and 5
have gone well for a few clips.

### Dictation

1. In Terminal type `aquarius-dictate --check`. Every line should say `yes`.
2. Open Text Editor and click in the page. Press Control-Command-D. A message
   says "Listening…".
3. Say two sentences, then press Control-Command-D again.
4. GNOME asks for permission to control the keyboard. Allow it. The words should
   appear. Are they right?
5. Do it again. GNOME should not ask a second time.
6. Try it in a web page and in Terminal.
7. Talk for a full minute, and note how long the words take to appear.
8. Close the lid for a minute, open it, and dictate again.

If something goes wrong, type this and copy what it says:

```
journalctl --user -b -u aquarius-dictate --no-pager
```

## Testing Steam and Game Mode

On the MacBook Neo, after it runs a version of AquariusOS that has them. Plug in
the charger, and be on Wi-Fi.

1. In Terminal type the `gamescope` line from
   [Gamescope in a window](#gamescope-in-a-window). A cube should turn.
2. Open **Steam** from your apps. Nothing shows at first, because it is
   downloading. Give it ten minutes.
3. Sign in. Install a small game you know, and play it for a few minutes. Try
   one made for Windows and one made for Linux if you can.
4. Save your work. Open **Game Mode** from your apps and say yes. Steam should
   fill the screen, sharp, with no login.
5. Check the trackpad, the sound, the brightness keys and a controller.
6. Start the same game from there.
7. Steam's power menu, bottom-left, then **Switch to Desktop**. GNOME should
   come back without a password.
8. Restart. The Mac should show the login screen, as always.
9. In Terminal type `aq snapshot status`. One line should say that Steam's games
   are left out. Then install a small game and delete it again: about the same room
   should be free as before.

If something goes wrong, copy what these say:

```
aq game status
journalctl --user -b -u 'gamescope-session-plus@steam' --no-pager | tail -n 80
systemctl status aurora-fex-mesa --no-pager
```

## Known gaps


- On the plain M5 chip (not the Pro), Aurora adds the start option
  `arm64.nomte`. An image cannot add it for one kind of Mac only, so that Mac
  needs it added by hand.
- Aurora's Fedora 45 packages come from its *testing* channel. There was no
  stable one for Fedora 45 when this was written.

## For whoever works on this next

- `build_files/11-mac-hardware.sh` has the kernel, the drivers and the reasons.
- `build_files/12-mac-nvidia-build.sh` compiles NVIDIA's driver, and
  `60-mac-nvidia.sh` installs it. Both only matter for the NVIDIA version.
- `build_files/88-mac-trim.sh` has the list of what is removed. When something
  gets an ARM version, delete its line there.
- `build_files/87-mac-prores.sh` has Apple's ProRes engine.
- `build_files/87-mac-dictate.sh` has dictation. `73-mac-dictate-build.sh`
  compiles its two programs, and `mac-speech-model.sh` makes the speech model
  on GitHub before the image is built, in about four minutes. GitHub keeps the
  result for the next build.
- `build_files/68-mac-gaming.sh` has Steam. Game Mode is the PC's step,
  `71-game-mode.sh`, with a few Mac branches, and `72-gamescope-build.sh`
  compiles its Gamescope.
- `build_files/21-mac-plymouth-build.sh` builds Plymouth, the program behind the star
  at startup, again with one change, and `21-mac-plymouth.sh` puts it in. The reason is
  in `mac_files/patches/plymouth/README.md`.
- `build_files/83-miracle-drive.sh` has the part of Miracle Drive that runs in the
  background. Guide: [drive.md](drive.md).
- `mac_files/` holds files that only the Mac image gets.
- `aquarius-mac-games-apart` keeps Steam's games out of the hourly snapshots. A
  snapshot skips a btrfs subvolume, so Steam's `steamapps/common` becomes one, at
  the same place. Steam's working folders (`downloading`, `temp`, `shadercache`)
  move in there, and links stay behind: Steam moves finished downloads into
  `common`, and between two subvolumes it would have to copy them. Don't turn all
  of `steamapps` into a subvolume. Proton would then show Windows games another
  path, `S:\common` instead of `S:\steamapps\common`.
  `tests/test-mac-games-apart.py` tries it on a real btrfs disk in a file, also
  with the power cut at every step.
- `aquarius-mac-tidy` makes room on the disk. ostree reserves the room for each file
  before it writes it, and btrfs never squeezes what goes into reserved room. So
  systems and Flatpak apps are squeezed afterwards. All other files are squeezed as
  they are written, because of the start option in
  `/usr/lib/bootc/kargs.d/07-mac-squeeze.toml`. `compress=` in `/etc/fstab` comes too
  late: the ramdisk opens the disk first, and what it says counts for all of it.
- `.github/workflows/build-mac.yml` builds, checks and rehearses. From
  `fedora-45` only, it then publishes to `:45-testing` and nothing else.
- bootc before 1.17.0 erased the Mac's start-up files during this kind of
  install ([bootc #2475](https://github.com/bootc-dev/bootc/pull/2475)).
  `aquarius-mac-convert` refuses to run with an older one.
- `aq_on_arm` in `build_files/aq-lib.sh` is how a shared script asks "is this
  the Mac image?".
