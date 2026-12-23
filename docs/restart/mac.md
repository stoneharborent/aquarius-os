# AquariusOS on a Mac

Started 2026-12-23. This is about Macs with Apple's own chips (M1 and later, and
the MacBook Neo). Older Intel Macs are ordinary PCs to AquariusOS.

> **Not ready to install.** The Mac image is built and checked by GitHub, and
> has never started on a real Mac. It is not published, so there is nothing to
> download yet. Please don't try to install it by hand.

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
| Published | yes | **no, not yet** |

Everything else runs the same build scripts. A change to the desktop reaches the
Mac by itself, and `tests/check-mac-recipe.sh` fails if a new step is added to
one recipe and forgotten in the other.

## What a Mac does without, for now

| Missing | Why |
|---|---|
| DaVinci Resolve | Blackmagic makes no version for ARM Linux |
| Aquarius Writer and Aquarius Editor | our own Linux versions are Intel/AMD only so far |
| OBS Studio and Blender | Flathub only has them for Intel and AMD. Fedora's own packages may fill the gap |
| Steam, Game Mode, Decky, the Gaming shelf | possible later, using Aurora's Steam |
| The virtual camera | its kernel part is only made for PC kernels |
| Fingerprint login | Aurora has it; it needs its own test first |

`aq resolve`, `aq game`, `aq decky` and `aq handheld` say they are not available
on a Mac.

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

## What has to happen before anybody installs this

1. **Put Aurora's own Fedora on the MacBook Neo** with their Mac app. It sets up
   the start-up partition and the firmware, which our image relies on. Back up
   the Mac first. Leave disk encryption off for this first test.
2. **Work out the switch.** Aurora's Fedora is made of packages and AquariusOS is
   one whole image, so the ordinary switching command does not work between
   them. This route still has to be found and tried.
3. **Try an update, then go back.** Going back must work with the start-up file
   as it is.
4. **Write the refresh** for the start-up file, with a backup and a way back.
5. **Decide to publish.** That one is Royce's.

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
- `.github/workflows/build-mac.yml` builds and checks. It cannot publish.
- `aq_on_arm` in `build_files/aq-lib.sh` is how a shared script asks "is this
  the Mac image?".
