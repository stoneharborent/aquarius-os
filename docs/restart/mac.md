# AquariusOS on a Mac

Started 2026-12-23. This is about Macs with Apple's own chips (M1 and later, and
the MacBook Neo). Older Intel Macs are ordinary PCs to AquariusOS.

> **Not ready to install.** The Mac image is built and checked by GitHub, and
> has started in a virtual computer, but never on a real Mac. The test version
> is for the bench MacBook Neo only.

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
| Steam, Game Mode, Decky, the Gaming shelf | possible later, using Aurora's Steam. Gamescope itself is here, see [below](#gamescope) |
| The virtual camera | its kernel part is only made for PC kernels |
| Fingerprint login | Aurora has it; it needs its own test first |

`aq resolve`, `aq game`, `aq decky` and `aq handheld` say they are not available
on a Mac.

## Gamescope

Gamescope runs a game in a window with its own private screen. The game can use
a small, fast picture size while the Mac's screen stays sharp. It is the same
Fedora package the AMD and Intel image has.

**Not tried on a real Mac yet.** To test it, open Terminal and type:

```
gamescope -w 1280 -h 800 -W 1920 -H 1200 -- vkcube
```

A window with a turning cube should open. Close the window to stop. The small
letters are the size the game sees, the capital letters the size of the window.
Add `-f` before the `--` for full screen.

If no window opens, copy what Terminal says.

- It works with games made for ARM Linux. Windows games and most Steam games
  also need Steam and Aurora's translation layer, which are not here yet.
- It does not start **Game Mode** (the Mac starting straight into Steam). That
  needs a Gamescope with Aurora's patch: `build_files/68-mac-gamescope.sh` says
  which one and why.

## Apple's firmware

The Wi-Fi chip needs a small program that belongs to Apple. We are not allowed
to give it away, so it is **not** in the image. Aurora's installer copies it out
of the Mac's own macOS, and AquariusOS reads it from there at every start.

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
| computer name, language, keyboard, time zone | Fedora itself |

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
   and changes nothing. The first time it downloads about 10 GB:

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

## Known gaps

- On the plain M5 chip (not the Pro), Aurora adds the start option
  `arm64.nomte`. An image cannot add it for one kind of Mac only, so that Mac
  needs it added by hand.
- Aurora's Fedora 45 packages come from its *testing* channel. There was no
  stable one for Fedora 45 when this was written.

- ProRes conversions made with `ffmpeg` use the processor, not Apple's ProRes
  engine. Aurora's ffmpeg can use the engine, but as far as its recipe shows it
  cannot make H.264 or H.265 with x264 and x265, so we kept the full one the PC
  images use. Worth another look once the image starts on a real Mac.

## For whoever works on this next

- `build_files/11-mac-hardware.sh` has the kernel, the drivers and the reasons.
- `build_files/88-mac-trim.sh` has the list of what is removed. When something
  gets an ARM version, delete its line there.
- `mac_files/` holds files that only the Mac image gets.
- `.github/workflows/build-mac.yml` builds, checks and rehearses. From
  `fedora-45` only, it then publishes to `:45-testing` and nothing else.
- bootc before 1.17.0 erased the Mac's start-up files during this kind of
  install ([bootc #2475](https://github.com/bootc-dev/bootc/pull/2475)).
  `aquarius-mac-convert` refuses to run with an older one.
- `aq_on_arm` in `build_files/aq-lib.sh` is how a shared script asks "is this
  the Mac image?".
