# ==============================================================================
# AquariusOS — the recipe for the operating system
# ==============================================================================
# PLAIN ENGLISH
#
# This file is a recipe. It says "start from Fedora's bare bootable image, then
# run our build scripts on top of it." GitHub Actions reads this file and turns
# it into a bootable operating system.
#
# You almost never need to edit THIS file. Day-to-day changes — adding a
# program, changing a default — happen in the numbered scripts in build_files/,
# and this file just lists them in order.
#
# ------------------------------------------------------------------------------
# WHAT CHANGED, AND WHY THIS FILE LOOKS NOTHING LIKE THE OLD ONE
# ------------------------------------------------------------------------------
# Until 2026-09-02, AquariusOS was built on top of Bazzite — a gaming OS that
# had already made several thousand decisions for us. We spent most of our time
# undoing those decisions.
#
# On 2026-09-02 Royce restarted the project on Fedora's BARE bootable image:
# a kernel, systemd, and a package manager, and nothing else. Every single
# program in AquariusOS is now here because we put it here.
#
# The full reasoning is in ../docs/base-distro-reassessment-2026-09.md.
# The short version is in docs/restart/README.md.
#
# The old Bazzite recipe still exists on the `main` branch and the six images it
# builds are still published, so nobody's computer breaks. Nothing on this
# branch is ever merged into `main`.
#
# ------------------------------------------------------------------------------
# THREE IMAGES COME OUT OF THIS ONE FILE
# ------------------------------------------------------------------------------
#   aquarius-os            for AMD and Intel graphics
#   aquarius-os-nvidia     for NVIDIA graphics
#   aquarius-os-handheld   the AMD one, for ONE handheld: Royce's ROG Xbox
#                          Ally X (phase G2, 2026-09-19)
#
# They are the same recipe. The only differences are two switches:
#
#   NVIDIA     0 means "no NVIDIA driver", 1 means "install it"
#   HANDHELD   0 means an ordinary PC, 1 means the Ally X: start into Game Mode,
#              and add the device layer that handheld needs
#
# They are never both 1 — the Ally X has AMD graphics. There is no second recipe
# and no if-this-image-then-that anywhere in the build scripts beyond those two
# switches, which is the house rule this project has always had.
#
# The word "next" is in the names on purpose. The Bazzite-era images are called
# `aquarius-os`, `aquarius-os-nvidia` and so on, and they are still installed on
# real machines. Publishing under new names means the new line cannot overwrite
# the old one by accident. They take the plain names when Phase R3 closes.
#
# ⚠️ ARGs WRITTEN HERE, ABOVE THE FIRST `FROM`, ARE THE ONLY ONES A `FROM` LINE
# CAN SEE. An ARG written after a FROM belongs to that one stage. Move these
# down and the build fails with a blank image name.
# ==============================================================================

# Which Fedora. Pinned on purpose: a floating tag would mean the OS could change
# release under us without anybody deciding to.
#
# ⚠️ THE NUMBER IS NOT WRITTEN HERE. It lives in ONE place, FEDORA_VERSION in
# aquarius-os.env, and the Justfile hands it to this file on every build
# (`just build` → `--build-arg FEDORA_VERSION=...`). Until 2026-11-25 the number
# was written in both places, which meant moving to a new Fedora was two edits
# that could disagree — and if they did, the one here was silently ignored.
#
# Leaving it blank here is deliberate: a build that skips the Justfile gets no
# Fedora version at all and stops at the first FROM line below with an
# "invalid reference" error, instead of quietly building some other Fedora.
# Build with `just build`, which is what GitHub Actions does.
ARG FEDORA_VERSION

# 0 = AMD/Intel image, 1 = NVIDIA image. Nothing else is a valid answer;
# build_files/60-nvidia.sh stops the build on anything else.
ARG NVIDIA=0

# 0 = an ordinary PC, 1 = the handheld image (phase G2, the ROG Xbox Ally X).
# It is read by exactly one build step, build_files/78-handheld.sh, which on a
# 0 does nothing except prove that none of the handheld layer arrived. That is
# what keeps the two desktop images unchanged by this whole phase.
ARG HANDHELD=0

# Where the pre-built NVIDIA kernel modules come from. See build_files/60-nvidia.sh
# and docs/restart/nvidia-notes.md for the whole story.
ARG AKMODS_NVIDIA_IMAGE=ghcr.io/ublue-os/akmods-nvidia-open

# Where the OTHER pre-built kernel modules come from — the ordinary ones, which
# for us means exactly one: v4l2loopback, the fake webcam behind OBS Studio's
# "Start Virtual Camera" button. Same publisher, same signing key, same reason
# (a kernel module has to be built for one exact kernel, and signed, or a
# machine with Secure Boot on will not load it).
#
# Unlike the NVIDIA box this one is fetched for BOTH images, because a webcam
# is not a graphics-card feature. build_files/62-virtual-camera.sh explains at
# length what happens when its kernel and ours drift apart, which they
# occasionally do.
ARG AKMODS_IMAGE=ghcr.io/ublue-os/akmods

# WHICH BUILD of those two boxes. These are glued straight onto the end of the
# two names above, so each one is EITHER a tag (starts with a colon) OR a
# fingerprint (starts with an @):
#
#   :main-44            "whatever Universal Blue published most recently"
#   @sha256:d7620a…     "this one exact build, forever"
#
# The default is the tag, which is how AquariusOS has always worked: every
# build picks up Universal Blue's newest kernel and drivers.
#
# ⚠️ SINCE 2026-10-06 THE NVIDIA IMAGE IS HELD ON AN OLDER BUILD. NVIDIA driver
# 615.71.09 crashes the RTX 5080 under sustained CUDA work (Xid 13), so the
# NVIDIA image is pinned to Universal Blue's boxes from 10 September 2026
# (driver 610.57.04, kernel 7.2.4). The pin itself lives in aquarius-os.env —
# the NVIDIA_PIN_* lines, with the full story and how to remove it — and the
# Justfile passes it in here only for the NVIDIA image. Nothing in this file
# needs to change to pin or un-pin.
ARG AKMODS_NVIDIA_REF=:main-${FEDORA_VERSION}
ARG AKMODS_REF=:main-${FEDORA_VERSION}

# The NVIDIA driver version the image MUST end up with, or empty for "any".
# Set from NVIDIA_PIN_DRIVER in aquarius-os.env while the pin above is on;
# build_files/60-nvidia.sh stops the build if the driver is anything else.
ARG NVIDIA_EXPECTED_DRIVER=

# Which xremap — the program behind Aquarius Keys, the Mac-style keyboard
# shortcuts. Nobody packages it for Fedora, so we compile it, and we compile
# ONE exact version. The commit id is the real pin: it is a checksum of the
# whole source tree, so unlike a tag it cannot be moved. Changing these two
# lines is how we move to a newer xremap, deliberately.
# See build_files/74-xremap-build.sh for the full story.
ARG XREMAP_VERSION=0.15.12
ARG XREMAP_COMMIT=7e6649e442ca445b781e4cf0e90c165f86e717db

# ------------------------------------------------------------------------------
# RETIRED 2026-09-15 — the three pieces of the Aquarius Desktop
# ------------------------------------------------------------------------------
# Three ARGs used to live here: LABWC_VERSION / LABWC_COMMIT, QUICKSHELL_VERSION
# / QUICKSHELL_COMMIT and AQUARIUS_SHELL_REPO / AQUARIUS_SHELL_REF. They pinned
# the window manager, the bar runtime and our own shell that made up the
# Aquarius Session.
#
# Royce retired that desktop on 15 September 2026 and asked for GNOME and KDE
# Plasma instead; on 19 October 2026 he made it GNOME only (step 4 below).
# Nothing in this file compiles a desktop any more; GNOME comes from Fedora's
# own packages, hand-picked.
#
# Nothing is lost: the shell repository is tagged `aquarius-session-final`, and
# the last image that shipped it is in the registry. The reasoning is in
# ../docs/decision-2026-09-15-two-desktops.md and the retired guide is
# docs/restart/history/aquarius-session.md.

# ------------------------------------------------------------------------------
# Our own files, gathered up so the build can reach them
# ------------------------------------------------------------------------------
# This "stage" is not part of the finished OS. It is a scratch pile that the
# build script reads from and that is thrown away afterwards, which is why none
# of our scripts end up inside the shipped image.
FROM scratch AS ctx
COPY build_files /build_files
COPY system_files /system_files
# The handheld image's own files. They are kept OUT of system_files/ on purpose:
# step 50 copies the whole of system_files onto every image with no filter, and
# a udev rule about an ASUS handheld — or a login-mode saying "game" — must
# never land on a desktop PC. Only build_files/78-handheld.sh copies these, and
# only when HANDHELD=1.
COPY handheld_files /handheld_files
COPY ingest /ingest
COPY tests /tests

# ------------------------------------------------------------------------------
# The NVIDIA driver parts — fetched ONLY when we are building the NVIDIA image
# ------------------------------------------------------------------------------
# This is a standard trick and it is worth understanding, because it looks
# strange the first time.
#
# We declare two stages with almost the same name:
#
#   nvidia-src-0   empty. Nothing in it at all.
#   nvidia-src-1   Universal Blue's published box of NVIDIA kernel modules
#                  (about 800 MB).
#
# Then a third stage picks between them BY NAME, using the NVIDIA switch:
#
#   FROM nvidia-src-${NVIDIA} AS nvidia-src
#
# A container build only builds the stages it actually needs. So on the AMD /
# Intel image, NVIDIA is 0, the name resolves to the empty stage, and the 800 MB
# download never happens. On the NVIDIA image it resolves to the real one.
#
# This is how "one recipe, two images" stays true without an `if` in the recipe.
FROM scratch AS nvidia-src-0
#
# (${AKMODS_NVIDIA_REF} is the tag or fingerprint explained at the top of this
# file — on the NVIDIA image it is currently the 2026-09-10 fingerprint.)
FROM ${AKMODS_NVIDIA_IMAGE}${AKMODS_NVIDIA_REF} AS nvidia-src-1
FROM nvidia-src-${NVIDIA} AS nvidia-src

# ------------------------------------------------------------------------------
# OUR OWN GAMESCOPE — compiled, and ONLY for the NVIDIA image
# ------------------------------------------------------------------------------
# WHY THIS EXISTS AT ALL. gamescope is the little compositor Game Mode runs
# inside. Fedora packages it, and on an AMD or Intel machine Fedora's copy is
# exactly right. On an NVIDIA card it draws a corrupted picture — a staircase-
# shaped band across the middle of Steam showing part of some other program's
# window. That is NVIDIA's own bug 5240452, photographed on Royce's RTX 5080 on
# 2026-09-17, and there is no fixed driver yet. Somebody has written the fix for
# gamescope's side; it is not upstream yet, so the NVIDIA image builds its own.
# The whole story: build_files/72-gamescope-build.sh and
# docs/restart/game-mode.md.
#
# THE SAME "TWO STAGES AND A NUMBER" TRICK AS THE NVIDIA MODULES ABOVE, because
# a Containerfile has no `if`:
#
#   gamescope-src-0   empty. Nothing in it at all. The AMD/Intel image takes
#                     this one, so it never spends a minute compiling anything.
#   gamescope-src-1   a throwaway Fedora container that compiles gamescope and
#                     leaves it in /out.
#   gamescope-src     whichever of the two ${NVIDIA} names.
#
# Nothing from the builder reaches the finished operating system except the one
# program and a text file saying which commit it came from.
FROM scratch AS gamescope-src-0
FROM quay.io/fedora/fedora:${FEDORA_VERSION} AS gamescope-src-1
ARG FEDORA_VERSION
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/72-gamescope-build.sh
FROM gamescope-src-${NVIDIA} AS gamescope-src

# ------------------------------------------------------------------------------
# The ordinary pre-built kernel modules — fetched for BOTH images
# ------------------------------------------------------------------------------
# No conditional trick here, because this one is wanted either way: it carries
# v4l2loopback, the fake webcam that OBS Studio's "Start Virtual Camera" button
# needs, and a webcam is not a graphics-card feature.
#
# Universal Blue publish this box already compiled and already signed with the
# same key as the NVIDIA modules above — the key this image already trusts. The
# alternative, compiling it here, would produce a module signed by nobody, which
# a computer with Secure Boot switched on refuses to load. Asking somebody to
# turn Secure Boot off so that OBS can pretend to be a webcam is not a trade we
# are willing to offer.
#
# ${AKMODS_REF} is the tag or fingerprint explained at the top of this file. It
# is pinned TOGETHER with the NVIDIA box on the NVIDIA image, because this box
# decides the kernel (step 5.8) and the NVIDIA driver needs that exact kernel.
# The AMD/Intel and handheld images keep the plain tag.
FROM ${AKMODS_IMAGE}${AKMODS_REF} AS akmods-src

# ------------------------------------------------------------------------------
# The X20's two speaker drivers — compiled here, HANDHELD IMAGE ONLY
# ------------------------------------------------------------------------------
# The ROG Xbox Ally X20 (board RC74XA) has silent speakers with Fedora's stock
# sound drivers. Two small patches to two of Fedora's own sound drivers fix it
# (proven on the handheld, 2026-10-16). A kernel driver only loads on the exact
# kernel it was compiled for, so this workshop compiles both, EVERY build, for
# the kernel this build will ship — read from the same Universal Blue box as
# step 5.8, so the two cannot disagree. The source is Fedora's own signed
# source package for that exact kernel. The whole story:
# build_files/78-handheld-audio-build.sh and docs/restart/handheld.md.
#
# THE SAME "TWO STAGES AND A NUMBER" TRICK AS gamescope ABOVE, keyed on
# HANDHELD instead of NVIDIA:
#
#   x20-audio-src-0   empty. The two desktop images take this one, so they never
#                     compile anything and nothing from here can reach them.
#   x20-audio-src-1   a throwaway Fedora container that compiles the two drivers
#                     and leaves them (and a note of what it did) in /out.
#   x20-audio-src     whichever of the two ${HANDHELD} names.
#
# Step 7g (78-handheld.sh) copies the two finished driver files in. Nothing
# else from this workshop reaches the operating system.
FROM scratch AS x20-audio-src-0
FROM quay.io/fedora/fedora:${FEDORA_VERSION} AS x20-audio-src-1
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=akmods-src,source=/,target=/ctx-akmods \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/78-handheld-audio-build.sh
FROM x20-audio-src-${HANDHELD} AS x20-audio-src

# ------------------------------------------------------------------------------
# The keyboard remapper — compiled here, so the finished OS never sees a compiler
# ------------------------------------------------------------------------------
# AquariusOS ships Mac-style keyboard shortcuts turned on. The program that
# does that is called xremap, it is written in Rust, and nobody packages it for
# Fedora — so we build it from its own published source at one pinned version.
#
# It is built in THIS stage, a plain Fedora container that exists only for the
# length of the build, because compiling Rust needs about a gigabyte of
# compiler and none of that belongs in a finished operating system. Only the
# two small finished programs are copied across, in step 75 below. Same
# pattern, same reason, as the NVIDIA stage above.
FROM quay.io/fedora/fedora:${FEDORA_VERSION} AS xremap-build
ARG XREMAP_VERSION
ARG XREMAP_COMMIT
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    XREMAP_VERSION="${XREMAP_VERSION}" XREMAP_COMMIT="${XREMAP_COMMIT}" \
    /ctx/build_files/74-xremap-build.sh

# The accent color's painter: one small C program, compiled here for the same
# reason. See build_files/79-accent-paint-build.sh.
FROM quay.io/fedora/fedora:${FEDORA_VERSION} AS accent-build
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build_files/79-accent-paint-build.sh

# ------------------------------------------------------------------------------
# ⚠️ THE kcm-build WORKSHOP IS GONE (2026-10-19)
# ------------------------------------------------------------------------------
# A workshop here compiled the KDE "Mac or Windows" page for Plasma's System
# Settings (build_files/73-keys-kcm-build.sh, source in kcm/). KDE Plasma left
# the image on 2026-10-19 — AquariusOS is GNOME only — so the page, its source
# and this workshop went with it. The Mac-or-Windows switch on GNOME is plain
# text files and needs no workshop. Everything is in git history.

# ==============================================================================
# THE THREE WORKSHOPS
# ==============================================================================
# Each of the three stages below is a full, ordinary Fedora container that gets
# thrown away when the build finishes. Compilers, header files and source code
# live here and NEVER reach the operating system — a single COPY line further
# down takes the finished result across and leaves everything else behind.
#
# This is the standard way to compile something for a container image, and it is
# why AquariusOS can ship a program Fedora does not package without also
# shipping a compiler.
#
# `quay.io/fedora/fedora` rather than `fedora-bootc`: the plain Fedora container
# is the same Fedora 44 userland with none of the bootable-image machinery,
# which is all a workshop needs. Same release means the compiled programs work
# on the finished image — this is not two different Fedoras.
#
# The workshops are independent of one another, so a build machine with the
# capacity runs them at the same time.
# ------------------------------------------------------------------------------

# ⚠️ THERE USED TO BE THREE MORE WORKSHOPS HERE, AND THEY ARE GONE (2026-09-15).
# labwc-build, quickshell-build and aquarius-shell-src compiled or fetched the
# Aquarius Session. That desktop was retired (in favour of GNOME and KDE Plasma
# then, GNOME alone since 2026-10-19), and GNOME comes from Fedora's own
# packages and needs no workshop at all.
# See ../docs/decision-2026-09-15-two-desktops.md.

# Resolve's small menu adapter runs INSIDE the Rocky 9 app container. Build it
# with that generation of libraries; compiling it on Fedora would make it ask
# the older container for C/C++ library functions it does not have. Only our
# finished adapter crosses into the OS, never Rocky's Qt or its compiler.
FROM quay.io/rockylinux/rockylinux:9 AS resolve-menu-build
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build_files/stage-resolve-menu.sh

# ==============================================================================
# THE OPERATING SYSTEM ITSELF
# ==============================================================================
# quay.io/fedora/fedora-bootc is Fedora's official "image mode" base: a real
# Fedora system, with a kernel and systemd and dnf, packaged as a container
# image that a computer can boot from directly. It contains no desktop, no
# browser, no drivers beyond the kernel's own — that is the point.
FROM quay.io/fedora/fedora-bootc:${FEDORA_VERSION}

# The ARGs above the first FROM are not visible down here — that is the rule,
# in both directions. Re-declaring them (with no value) inherits them.
ARG FEDORA_VERSION
ARG NVIDIA
ARG HANDHELD

# Which of the three images is this, and who publishes it. The build script writes
# these into the OS so that `bootc upgrade` knows where to look for updates and
# the About page knows what to call itself. The defaults mean a plain
# `podman build .` with no arguments still produces a sensible image.
ARG IMAGE_NAME=aquarius-os
ARG IMAGE_VENDOR=stoneharborent

# ------------------------------------------------------------------------------
# The build, in ten steps
# ------------------------------------------------------------------------------
# Each RUN below is one layer of the finished image. They are separate on
# purpose rather than one giant step: a computer downloading an update only has
# to fetch the layers that actually changed, so a branding tweak is a small
# download instead of a two-gigabyte one.
#
# Every step borrows the same scratch pile:
#   /ctx          our scripts (/ctx/build_files), settings files
#                 (/ctx/system_files) and the ingest helper (/ctx/ingest)
#   /ctx-nvidia   the NVIDIA parts — empty on the AMD/Intel image, see above
#   /ctx-akmods   Universal Blue's common box of ready-made, already-signed
#                 kernel modules (the virtual camera and the Xbox drivers) —
#                 and, inside it, a copy of the exact kernel they were built
#                 for, which is the kernel AquariusOS ships. Both images.
# A mount is borrowed for the length of one command and leaves nothing behind,
# which is why none of our scripts end up inside the finished OS.
#
# The step numbers match the file names in build_files/, so the build log and
# the folder listing read in the same order.

# 1. Software sources: RPM Fusion, so the media step below has something to
#    install from.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/10-repos.sh

# 2. Hardware and media: graphics, sound, networking, Bluetooth, power,
#    firmware, filesystems, and the full set of video and audio codecs. This is
#    the step that makes a camera file open at all.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/20-hardware-media.sh

# 3. The session floor: the login screen, the sandboxing plumbing every modern
#    app expects, Flatpak with Flathub, the fonts, and containers.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/30-session.sh

# 4. The desktop: a deliberately short list of GNOME, not the whole of it.
#
#     ⚠️ GNOME ONLY, SINCE 2026-10-19. From 2026-09-15 a step 4b here added KDE
#     Plasma beside it (build_files/41-kde-desktop.sh) so Royce could bench
#     both. On 2026-10-19 he chose: "Remove the first login screen where you can
#     choose the desktop version and just go full GNOME." Step 4b is gone, the
#     login screen offers GNOME and nothing else, and an account whose last
#     login was Plasma is pointed at GNOME at boot by aquarius-login-mode.
#     Decision record: ../docs/decision-2026-10-19-gnome-only-and-open-drives.md.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/40-gnome-desktop.sh


# 5. How that desktop looks and behaves out of the box: Ice light theme, our
#    wallpaper, our fonts, our dock, our logo. This step also copies in
#    everything under system_files/.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/50-aquarius-desktop.sh

# 5.5 The Resolve menu adapter, built in the Rocky 9 workshop above, is copied
#     in. It is laid out exactly like the root of a Linux system, so this is a
#     straight copy with no rearranging.
#
#     ⚠️ THIS STEP USED TO BE THE AQUARIUS DESKTOP (2026-09-15). Three more
#     COPY lines and 55-aquarius-session.sh lived here: our own shell on the
#     labwc window manager, added beside GNOME. Royce retired that desktop and
#     asked for GNOME and KDE Plasma instead (GNOME alone since 2026-10-19).
#     What that step installed and is NOT lost: libnotify, zenity and wlr-randr
#     moved up to step 3, because the features that use them (drive
#     notifications, the Resolve launcher) do not belong to any one desktop. Everything else it did was about a desktop that no longer
#     exists. See ../docs/decision-2026-09-15-two-desktops.md.
COPY --from=resolve-menu-build /aq-stage/ /

# 5.6 The app icons — the eight pictures Royce looks at every day. The
#     desktop and the login screen use them.
#
#     Nothing is DRAWN here. The two icon themes were drawn on the Mac by
#     branding/render-app-icons.sh, committed, and copied in with everything
#     else under system_files/ at step 5. This step reads every one of them
#     back and refuses to build an image where an icon is missing, is the wrong
#     size, or is filed under a name no program will ever ask for.
#
#     ⚠️ WHY THAT IS WORTH A STEP OF ITS OWN. A missing icon is not an error
#     anywhere. Our themes say Inherits=Adwaita,hicolor, so anything we fail to
#     provide falls silently through to GNOME's artwork and the machine looks
#     perfectly fine — it just is not AquariusOS. There would be no red text to
#     find. This step is the red text.
#
#     After step 4, so that the desktop is fully in place — and after
#     step 5, whose settings file names Aquarius-Ice as the default and whose
#     dconf write does the same for the login screen.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build_files/56-aquarius-icons.sh

# ⚠️ STEP 5.7 IS GONE (2026-09-15). It was the operating system's half of the
#     Aquarius Session's lock screen: the /etc/pam.d/aquarius-lock rules, the
#     lock-before-sleep service, and wlopm to blank the monitor. GNOME brings a
#     complete, maintained lock screen of its own, with its own PAM rules and
#     its own idle handling, so none of ours is needed or wanted. Locking is
#     Super+L (and Control-Command-Q in Mac mode). See
#     docs/restart/desktops.md and docs/restart/history/aquarius-session.md.

# 5.8 The kernel pin. Runs on BOTH images, and must run before ANY step that
#     installs a kernel module.
#
#     Four features in this image are kernel modules — the NVIDIA driver, the
#     OBS virtual camera, and the two Xbox controller drivers — and a kernel
#     module only loads on the exact kernel it was built against. All four come
#     ready-made and already signed from Universal Blue, built against whichever
#     Fedora kernel they last rebuilt on. This step makes that kernel OUR kernel,
#     swapping it in from the copy Universal Blue ship inside the module box for
#     exactly this purpose.
#
#     ⚠️ IT USED TO LIVE INSIDE STEP 6, AND THAT WAS THE BUG. Step 6 does nothing
#     on the AMD/Intel image, so the AMD/Intel image had no pin at all: the first
#     time Fedora got ahead of Universal Blue it published, green, with no
#     virtual camera and no Xbox drivers (build 33900370878, 2026-09-04).
#     One decision, one place, both images. See docs/restart/kernel.md.
#
#     The five ARGs below only let steps 5.8 and 6 PRINT which build of
#     Universal Blue's boxes they were given (and, while the NVIDIA driver pin
#     is on, check the driver version) — so the build log always says plainly
#     which driver and kernel went in. They are declared here, not at the top
#     of the stage, so steps 1–5 above are not affected by them.
ARG AKMODS_NVIDIA_IMAGE
ARG AKMODS_NVIDIA_REF
ARG AKMODS_IMAGE
ARG AKMODS_REF
ARG NVIDIA_EXPECTED_DRIVER
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=nvidia-src,source=/,target=/ctx-nvidia \
    --mount=type=bind,from=akmods-src,source=/,target=/ctx-akmods \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    NVIDIA="${NVIDIA}" \
    AQ_AKMODS_BOX="${AKMODS_IMAGE}${AKMODS_REF}" \
    /ctx/build_files/58-kernel-pin.sh

# 6. NVIDIA. Does nothing at all on the AMD / Intel image.
#
#    After step 5.8, always: the driver has to be installed against the kernel
#    that is finally in the image, and this step now CHECKS that match rather
#    than making it.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=nvidia-src,source=/,target=/ctx-nvidia \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    NVIDIA="${NVIDIA}" \
    AQ_NVIDIA_BOX="${AKMODS_NVIDIA_IMAGE}${AKMODS_NVIDIA_REF}" \
    AQ_NVIDIA_EXPECTED_DRIVER="${NVIDIA_EXPECTED_DRIVER}" \
    /ctx/build_files/60-nvidia.sh

# 6b. DaVinci Resolve — everything except Resolve.
#
#     Resolve itself is NOT in this image and never will be: Blackmagic's
#     licence does not allow anyone else to hand out their installer. What is
#     here is everything around it — the setup that builds a Rocky Linux
#     container on the user's own machine and installs the user's own download
#     into it, the launcher, the `aq resolve` commands, the USB rules for
#     licence dongles and control panels, and the graphics-card plumbing.
#
#     Resolve runs in a container because it carries its own copy of GLib from
#     2021, which clashes with any modern Linux's own and kills it before its
#     window opens. Enterprise Linux still carries the matching version, so in
#     there the clash cannot happen. That container is built separately by
#     resolve-runtime/Containerfile, and step 6b2 below puts it into the NVIDIA
#     edition so that setting Resolve up needs no download of ours at all.
#
#     After step 6 because the NVIDIA checks read what step 6 installed.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    NVIDIA="${NVIDIA}" /ctx/build_files/62-resolve-runtime.sh

# 6b2. DaVinci Resolve in the apps from day one, and — on the NVIDIA edition —
#      the environment it runs in carried inside the image.
#
#      ⚠️ STILL NOT ONE BYTE OF BLACKMAGIC'S. This is OUR Rocky Linux container
#      — a userland with the libraries Resolve needs and no video editor in it —
#      fetched from the public package this repository publishes. The person
#      still downloads Resolve from Blackmagic themselves, which is the one step
#      their licence does not allow anybody to take off them.
#
#      Before this, setting Resolve up was fifteen minutes and nearly all of it
#      was downloading a gigabyte. Now it is already here, the first login
#      builds the container out of it in the background, and what is left for
#      the person is their own download and about three minutes. It also makes
#      setting Resolve up possible with no internet connection at all.
#
#      ⚠️ TWO DIFFERENT QUESTIONS, AND THEY HAVE DIFFERENT ANSWERS.
#
#      THE ICON IS ON BOTH EDITIONS (Royce, 2026-09-17). This step also puts
#      "DaVinci Resolve" in the app grid and on the dock — wearing OUR drawn
#      mark, never Blackmagic's, because none of their software is on the
#      machine yet — and folds the old "Install DaVinci Resolve" entry into it
#      so there is one icon and not two. Resolve installs and runs on AMD; it is
#      the GPU processing Blackmagic do not support, and the setup window says
#      so on its first page before anybody commits to it. Leaving the flagship
#      application out of one edition's menu would be the worse answer.
#
#      THE 330 MB ENVIRONMENT IS NVIDIA ONLY. An icon costs nothing; a third of
#      a gigabyte in everybody's download does, and Blackmagic support NVIDIA on
#      Linux and nothing else. So the AMD/Intel edition fetches the environment
#      when somebody asks for it — seven steps, about fifteen minutes, exactly
#      as every edition did before 2026-09-16 — and this step proves the archive
#      is NOT in that image, since system_files/ is one tree copied into both.
#
#      After 6b because it reads the shipped setup script back and runs its
#      tests against the copy in this image.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    NVIDIA="${NVIDIA}" /ctx/build_files/63-resolve-runtime-bake.sh

# 6c. The virtual camera. Runs AFTER step 5.8, because that step sometimes
#     replaces this image's kernel and a kernel module belongs to one exact
#     kernel — ask the question before the swap and the answer is about a kernel
#     that is no longer here. Since 2026-09-04 a mismatch here STOPS THE BUILD:
#     the kernel is pinned, so a mismatch can only mean something is broken.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=akmods-src,source=/,target=/ctx-akmods \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/62-virtual-camera.sh

# 7. Identity. The OS learns to call itself AquariusOS.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    IMAGE_NAME="${IMAGE_NAME}" IMAGE_VENDOR="${IMAGE_VENDOR}" NVIDIA="${NVIDIA}" \
    HANDHELD="${HANDHELD}" \
    /ctx/build_files/70-image-info.sh

# 7b. Aquarius Keys: Mac-style keyboard shortcuts, on by default. Installs the
#     two remapper programs built in the xremap-build stage above, and checks
#     the rule files, the service and the `aq keys` switch that came in with
#     system_files at step 5.
#
#     Since 2026-09-16 it also checks the GRAPHICAL switch for the same choice:
#     the GNOME toggle in the quick settings menu (plain text files, already in
#     the image from step 5). It just runs `aq keys`, so the whole feature stays
#     in one step and is checked in one place. (Until 2026-10-19 there was a
#     second switch for KDE Plasma, built in a kcm-build workshop; it left with
#     Plasma.)
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=xremap-build,source=/out,target=/ctx-xremap \
    /ctx/build_files/75-aquarius-keys.sh

# 7c. The creator layer: Aquarius Editor and Aquarius Writer baked in, the list
#     of creator Flatpaks that arrive on first boot, the extra permissions those
#     apps need, and the ingest helper promoted to a proper feature.
#
#     This is the largest step in the build by a distance — it downloads and
#     unpacks two apps that together come to several gigabytes — which is why it
#     is its own layer: a change anywhere else in the build does not make anybody
#     download it again.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/64-creator-apps.sh

# 7d. The window that offers those apps to a person: "Your creator apps", which
#     opens by itself the first time somebody logs in and lives in the app grid
#     afterwards as "Aquarius Apps".
#
#     ⚠️ NOTHING INSTALLS ITSELF ANY MORE (Royce's call, 2026-09-04). Step 7c
#     ships the list; this step ships the choosing. The service that used to go
#     and fetch every app at first boot is present but switched off, and this
#     step fails the build if it is ever switched back on.
#
#     After step 7c because it reads that step's list with the real parser — the
#     check whose absence let an image ship that could not read its own list.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/66-creator-apps-chooser.sh

# 7d-bis. The welcome — the window that comes BEFORE that one, and the thing a
#     brand-new person actually meets first:
#
#         Step 1 of 3   How should keyboard shortcuts work?   Mac, or Windows.
#         Step 2 of 3   Your creator apps.                    (step 7d's window)
#         Step 3 of 3   You're set.                           Three tips, and out.
#
#     ⚠️ THIS STEP TAKES THE FIRST LOGIN AWAY FROM STEP 7d (Phase R5,
#     2026-09-04). Until now the creator-apps window opened itself at a first
#     login; now the welcome does, and opens that window as its own second step.
#     Step 7d fails the build if its old first-login entries come back, because
#     two windows opening at somebody's very first login is a fault nobody would
#     see until the one moment it matters.
#
#     After step 7d because it checks that window's flag, and because both are
#     drawn with the GTK 4 and libadwaita pieces step 7d asks for by name.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/67-welcome.sh

# 7e. Aquarius Installer — the one app that installs anything. Download
#     something, double-click it, one window says what it is and where it will
#     go, press Install, the icon is in your apps. The same three seconds
#     whether the file was an .rpm, a .deb, an AppImage, a .flatpakref or a
#     tarball with a program inside it.
#
#     ⚠️ IT NEVER CHANGES THE OPERATING SYSTEM, AND THAT IS THE DESIGN (Royce's
#     decision, 2026-09-08). /usr is read-only here and updates replace the
#     whole image, which is exactly why updates always work; a package that
#     wants to be part of the system is refused, in plain words, rather than
#     half-installed. Nor does it ever run a package's own install scripts, and
#     nor does it convert one kind of package into another.
#
#     ⚠️ THIS STEP HIDES THE STEP 7d WINDOW FROM THE APP GRID. "Aquarius Apps"
#     is still the welcome's second step and still the one catalogue behind the
#     Installer's suggestions — it just no longer has an icon of its own, because
#     two app-store-shaped icons is how somebody ends up in the wrong one.
#
#     After 7c and 7d because it reuses both of their halves: the privileged
#     Flatpak helper (which grows three more jobs here) and the shared window
#     pieces. After 7d-bis because it checks the welcome still opens the chooser
#     by its full path, which is what makes hiding the icon safe.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/65-installer.sh

# 7f. Every drive mounts by itself, with no password — the ones inside the
#     computer at login, and the ones you plug in the moment you plug them in.
#     The agent, the user service and the polkit rule all arrived with
#     system_files at step 5; this confirms udisks2 is there (from step 2),
#     checks the agent loads with no screen, and — the sensitive part — runs the
#     agent's never-touch list against fake drives (the disk the OS is on, the
#     EFI partition, Windows Recovery, swap, hidden and encrypted partitions…)
#     and checks the polkit rule is still for the person at the screen only.
#
#     ⚠️ CHANGED 2026-10-19. Until then inside drives asked for a password (or,
#     from 2026-09-14, asked once and were written into /etc/fstab by step 83).
#     Royce asked for every drive to just mount, so step 83 is gone and this
#     step's old "internal disks must ask" gate is reversed on purpose. See
#     ../docs/decision-2026-10-19-gnome-only-and-open-drives.md.
#
#     After step 5 (its files) and step 2 (udisks2, exfatprogs, ntfs-3g).
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build_files/76-automount.sh

# 7g. The "Check for Update" window the Aquarius logo menu opens (and `aq
#     update`). A GTK 4 / libadwaita face on `bootc upgrade`, built on the same
#     shared window pieces as the Resolve and welcome windows. This checks it
#     loads with no screen, its launcher entry is valid, and `aq update` is
#     wired up.
#
#     After step 7 (it reads the version out of image-info.json) and step 5 (its
#     files and the shared aquarius_ui).
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build_files/77-updater.sh

# ⚠️ STEP 7h IS GONE (2026-09-15). It existed for one bench bug of 6 September
#     2026: inside the Aquarius Session, GNOME's Settings said "No Bluetooth
#     Found" while a Bluetooth mouse was in use, because our session did not
#     start the small helper (/usr/libexec/gsd-rfkill) that publishes the
#     answer. The fix was a service of ours, switched on for the Aquarius
#     session ONLY — GNOME runs its own copy and two would fight over one bus
#     name.
#
#     With the Aquarius Session retired there is no session left that fails to
#     start that helper: GNOME starts it. The service, its /usr-shipped
#     "switched on" link and this step are removed rather than ported to a bug
#     GNOME does not have.

# 7i. When the USB4 / Thunderbolt chip does not wake up, try it again — instead
#     of leaving every drive on a dock invisible.
#
#     ⚠️ THE BENCH BUG OF 7 SEPTEMBER 2026. The chip that runs the fast USB-C
#     sockets needs a driver like a graphics card does, and on the twelfth boot
#     in a row it did not get one:
#
#         thunderbolt 0000:70:00.0: probe with driver thunderbolt failed with error -110
#
#     -110 means "nothing answered in time". Every USB4 socket then went quiet,
#     and Royce's USB4 SSD on its Thunderbolt dock was INVISIBLE — no udisks
#     object, nothing for step 7f's automount agent to mount, nothing in
#     `lsblk`. The mounting machinery was healthy; there was no drive for it to
#     see.
#
#     What ships is a program that asks the kernel to attach that driver again,
#     and resets the chip once if asking is not enough, plus `aq usb4 status`
#     and `sudo aq usb4 retry`. It is a retry, not a cure: a chip whose firmware
#     has genuinely locked up comes back only with a full power-off.
#
#     ⚠️ NOT SWITCHED ON BY A .wants SYMLINK, ON PURPOSE. A udev rule starts it
#     when a PCI device of class 0x0c0340 turns up, which udev replays at every
#     boot for hardware already present — so it runs on machines that have the
#     chip and on no machine that does not. This step fails the build if an
#     [Install] section or a .wants symlink ever appears.
#
#     The program, the rule and the unit all arrived with system_files at step
#     5; this step reads them, and runs the program's --dry-run, which is
#     designed to work in a container with no such hardware. It also asks for
#     `bolt` by name — Fedora's Thunderbolt device manager, which `aq usb4
#     status` and the docs both use — rather than trusting that GNOME keeps
#     pulling it in.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/79-usb4-rescue.sh

# 7j. Reading a Mac drive.
#
#     Royce works on a Mac and on this computer. A drive that comes off the Mac
#     is formatted APFS, and until this step plugging one in did nothing at all:
#     Linux's kernel cannot read APFS, so step 7f's automount agent asked
#     udisks2 to mount it and udisks2 had nothing to mount it with.
#
#     What this installs is `apfs-fuse`, from Fedora's own repository, which
#     reads APFS in ordinary user space. It is READ-ONLY, and that is the honest
#     ceiling rather than an unfinished feature: Apple has never published how
#     APFS works, so every program on Linux that WRITES it is working from
#     guesswork, and guessing is not a thing to do with somebody's only copy of
#     a shoot. "Plug the Mac drive in, copy the files off it" is the feature.
#
#     ⚠️ NOTHING IN THIS PATH IS PRIVILEGED, AND THAT IS THE DESIGN. A udev rule
#     hands an APFS device to whoever is logged in at the screen — the same
#     standard mechanism that gives you your own webcam — and apfs-fuse then
#     runs as that person. There is no service of ours, no polkit rule, no
#     setuid program of ours and no password anywhere. The argument for why that
#     is safe is written in the rule file itself: AquariusOS is never installed
#     on APFS, so "this device is APFS" is the same statement as "this device is
#     not the system disk".
#
#     ⚠️ AND EVERY FAILURE OF THIS FEATURE LOOKS THE SAME: you plug the drive in
#     and nothing happens. A missing package, a device you may not open, a
#     folder you may not write to, a setuid bit that is not set — none of them
#     produces an error anybody sees. So the step asks about each one by name,
#     and runs the real code against three captured Mac drives and a fake bus.
#
#     After step 7f (the automount agent it extends) and step 5 (its files).
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/82-apfs-drives.sh

# ⚠️ STEP 7d-ii IS GONE (2026-10-19). It was build_files/83-remembered-drives.sh:
#     an INSIDE drive asked "Mount every login?" once, and a yes was written into
#     /etc/fstab by a privileged helper of ours. Royce retired that question —
#     every inside drive now mounts at login with no prompt (step 7f). Lines it
#     already wrote on somebody's machine keep working; `aq drives remembered`
#     lists them. See ../docs/decision-2026-10-19-gnome-only-and-open-drives.md.

# 7e. The gaming layer: Steam, Proton's supporting cast, gamescope, gamemode,
#     MangoHud, the 32-bit graphics libraries a Windows game needs, and the
#     Xbox controller drivers. In BOTH images — this machine is meant to be a
#     good gaming PC out of the box, not after a setup guide.
#
#     It borrows both boxes of ready-made kernel modules: the NVIDIA one for
#     its 32-bit driver libraries (already downloaded by step 6, so this costs
#     nothing extra), and Universal Blue's common one for xone and xpadneo.
#
#     ⚠️ AFTER STEP 5.8, ALWAYS. That step sometimes replaces this image's
#     kernel, and a kernel module belongs to one exact kernel — ask before the
#     swap and the answer is about a kernel that is no longer here. Since
#     2026-09-04 a mismatch here STOPS THE BUILD, exactly like the virtual
#     camera in step 6c, because the pin means a mismatch is a real fault.
#
#     There is no handheld support in here, on purpose — that is phase G2.
#     Game Mode is no longer missing: Royce reversed standing decision 6 on
#     2026-09-17 and it is built by step 7f, immediately below.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=nvidia-src,source=/,target=/ctx-nvidia \
    --mount=type=bind,from=akmods-src,source=/,target=/ctx-akmods \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    NVIDIA="${NVIDIA}" /ctx/build_files/68-gaming.sh

# 7f. Game Mode — Steam owning the whole screen, and the switch both ways.
#
#     Phase G1, and the reversal of standing decision 6: Royce asked for Game
#     Mode back on 2026-09-17 (docs/decision-2026-09-17-game-mode-and-handheld.md)
#     because editing works now and a machine that games from the sofa is worth
#     having. Step 7e above made games RUN; this one gives them the console-style
#     interface and a password-free way in and out of it.
#
#     It takes three packages from Terra completely unmodified — the session, its
#     Steam half, and Valve's handheld service (installed for the future ROG Ally
#     image and left switched OFF) — and adds AquariusOS's own half of the
#     switch, which nobody had written for us: our /usr/libexec/os-session-select,
#     a polkit-gated root helper, a "Game Mode" launcher, `aq game`, and
#     a once-per-boot service that keeps a cold boot honest.
#
#     ⚠️ A COLD BOOT ON THESE IMAGES IS UNCHANGED. /etc/aquarius/login-mode ships
#     as `desktop` and the step fails the build if it ever ships as `game`.
#
#     ⚠️ AFTER STEP 7e, ALWAYS. Step 7e adds Terra and then removes it again,
#     because a Terra repository file left behind stops the installer ISO from
#     building. This step does the same dance for itself; running it FIRST would
#     mean step 7e re-adding Terra after this one had cleaned it up.
#
#     On the NVIDIA image it also installs the gamescope compiled by the builder
#     stage near the top of this file, beside Fedora's rather than over it, and
#     points the Game Mode session at it. The AMD/Intel image keeps Fedora's and
#     the mount below is an empty stage for it.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=gamescope-src,source=/,target=/ctx-gamescope \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    NVIDIA="${NVIDIA}" /ctx/build_files/71-game-mode.sh

# 7g. The handheld layer — phase G2, and the whole of the third image.
#
#     On the two DESKTOP images this step installs nothing at all. It runs, it
#     checks that not one piece of the handheld layer arrived, and it stops.
#     That is deliberate: it is the standing proof that this phase cannot change
#     the computer Royce edits on.
#
#     On the HANDHELD image it adds the five things a ROG Xbox Ally X needs that
#     a PC does not: InputPlumber (so the built-in controller reaches Steam as
#     ONE Xbox pad, with its paddles and its gyro), Valve's steamos-manager and
#     powerstation (so Steam's power sliders move real hardware), the power
#     button daemon, two small udev rules about sleep, and the cold-boot setting
#     flipped to `game` — because a handheld with no keyboard cannot get past a
#     password box.
#
#     ⚠️ FEDORA'S KERNEL IS UNCHANGED — BUT TWO SOUND DRIVERS ARE ADDED, FOR ONE
#     BOARD. Until 2026-10-21 this said "no kernel change", and the kernel itself
#     still is never replaced or recompiled here. What changed: the ROG Xbox
#     Ally X20 (board RC74XA) has silent speakers with Fedora's stock sound
#     drivers, so the handheld image also carries two patched copies of
#     Fedora's own sound drivers, compiled for this image's exact kernel in the
#     x20-audio-src workshop above, and a loader that uses them only on an
#     RC74XA (falling back to Fedora's drivers on anything else). They are
#     unsigned, so they need Secure Boot OFF. The desktop images get none of it
#     and this step proves so. What the kernel cannot do for the controller yet
#     (rumble, dead zones, remapping) is still a separate decision.
#
#     ⚠️ AFTER STEP 7f, ALWAYS, for two reasons. Step 7f adds Terra and removes
#     it again — running this one first would mean 7f re-adding Terra after this
#     had cleaned up, and a leftover Terra file stops the installer ISO from
#     building. And this step installs Terra's `steamos-manager-powerstation`,
#     whose RPM replaces the plain `steamos-manager` that 7f installs; doing
#     that in the other order would put the plain one back.
#
#     The step is numbered 78 because 72 to 77 were already taken. It belongs
#     here, immediately after Game Mode.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=x20-audio-src,source=/,target=/ctx-x20audio \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    HANDHELD="${HANDHELD}" /ctx/build_files/78-handheld.sh

# 7h. Decky Loader — OFFERED, never baked. Phase G3.
#
#     Decky Loader adds a plugins menu INSIDE Game Mode: in Steam's full-screen
#     interface you press the "..." button on the right and there is an extra
#     tab with a plug on it — battery readouts, per-game power profiles, screen
#     recorders, written by other people. ⚠️ It only ever appears in Game Mode.
#     Steam in a window on the desktop will never show it, and nothing can be
#     configured to change that.
#
#     ⚠️ THIS STEP INSTALLS NO DECKY. Standing decision 4 — apps live outside
#     the image where they can — and Decky is the clearest case of it: it is
#     somebody else's program, downloaded from GitHub, it runs as a background
#     service AS THE ADMINISTRATOR, and the file that starts it names ONE
#     person's home folder. So the step adds exactly three things: `jq` (the
#     small program that reads GitHub's answer about which release is newest),
#     and read-back checks on the `aq decky` command and the "Decky Loader"
#     launcher, both of which arrived with system_files at step 5.
#
#     Most of the step then PROVES THE ABSENCE of everything else — no
#     plugin_loader.service, no /home/deck, no downloaded PluginLoader, no
#     ~/homebrew — and stops the build if any of it is ever there. That check
#     is the whole safety of "offered, never baked".
#
#     ⚠️ NOT GATED, unlike step 7g. The handheld layer is switched off on the
#     desktop images because it must be unable to change the computer Royce
#     edits on. Decky is three files and one 400 KB package, it is useful on
#     every image that has Game Mode, and every image has Game Mode — so it is
#     offered on all three and each person decides for themselves.
#
#     After step 7f because it is a Game Mode feature and its checks read the
#     image Game Mode built; nothing in it touches Terra, the kernel or the
#     graphics driver.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/81-decky.sh

# 7k. Homebrew — the `brew` command, on both images, because Royce asked for it.
#
#     Homebrew is a software shop you use by typing rather than by clicking:
#     `brew install ffmpeg`. It is the thing a tutorial means when it says
#     "install it with brew", and it is the one piece of a Mac workflow a
#     creator coming across genuinely misses. It does NOT replace the app
#     chooser or Aquarius Installer — those are for applications with windows.
#     This is for command-line tools.
#
#     ⚠️ THIS STEP LOOKS BACK TO FRONT AND THE REASON IS WORTH KNOWING.
#     Homebrew insists on living at /home/linuxbrew/.linuxbrew, and on this
#     operating system /home is a signpost pointing at /var/home. /var belongs
#     to the person and is NEVER replaced by an update — so a Homebrew baked in
#     there would reach machines installed from a disc and never reach a machine
#     that simply ran `bootc upgrade`. Half our users would have `brew`, half
#     would not, and nothing would make that visible.
#
#     So the step installs Homebrew for real, packs it into one compressed file
#     in /usr (which every update DOES carry), and deletes it from /var again.
#     aquarius-brew-setup.service unpacks that file on the machine, once, at the
#     first boot that finds no brew. Universal Blue's images solve it the same
#     way; ours is the same shape with our own names and our own ownership rule.
#
#     The happy consequence: a computer that installed AquariusOS before this
#     existed gets `brew` on its first boot after taking this image.
#
#     Everything else it needs arrived with system_files at step 5: the setup
#     and weekly-refresh programs, their units, the /etc/profile.d snippet that
#     puts brew on PATH in a terminal, and the environment.d file that does the
#     same for apps started from the dock.
#
#     Before step 8 because step 8 rebuilds the boot ramdisk and nothing here
#     touches the kernel; after 7e simply to keep the step numbers reading in
#     the same order as the folder.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/69-homebrew.sh

# 7n. Swift — the programming language, on the OS out of the box.
#
#     Royce asked for this on 2026-09-14 (FEATURES 022): open a terminal on a
#     brand-new machine, type `swift --version`, and get an answer, the same
#     way `python3 --version` already answers. This installs the whole
#     toolchain — the compiler, `swift build` / `swift run` / `swift package`,
#     the interactive prompt, Foundation, and `sourcekit-lsp` for editors.
#
#     ⚠️ SWIFT.ORG'S OWN INSTALLER IS NOT AN OPTION HERE. `swiftly` stops on
#     Fedora with "Unsupported Linux platform", and the loose tar files
#     swift.org offers instead are built against Ubuntu's libraries. Fedora
#     packages the toolchain itself as `swift-lang`, which is the supported
#     path on this operating system. Do not later "fix" this with a tarball.
#
#     ⚠️ THIS IS THE LARGEST SINGLE THING ON THE IMAGE — roughly 3 GB, because
#     a compiler ships its own clang, linker, debugger and standard library.
#     Royce accepted that cost knowingly. The step PRINTS the real measured
#     size every build so it is never a surprise. If image size ever has to
#     come down, this is the first thing to look at, and the answer would be
#     to move Swift into the first-login app chooser — not to trim pieces off
#     a compiler.
#
#     The step's real check is not `swift --version`; it is building and
#     running a hello-world with the actual `swift build` and `swift run`,
#     in a throwaway folder that is deleted again. If that cannot run inside
#     the build container it degrades to a compile-only check and says so
#     loudly in the log.
#
#     Nothing here touches the kernel, so it sits before step 8 (which rebuilds
#     the boot ramdisk) and after 7k, purely so the step numbers read in the
#     same order as the folder.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/84-swift.sh

# 7o. Snapshots of your files — like Time Machine.
#
#     Royce approved this on 2026-12-18 (FEATURES 014's deferred "home
#     snapshots"). Every hour a frozen, read-only picture of the home folder
#     is taken, so a file deleted or saved over by mistake can be copied back:
#     `aq snapshot restore FILE`, or browse /var/home/.snapshots in Files.
#     This installs snapper, switches its hourly and cleanup timers on from
#     /usr, and adds the boot-time service that tells snapper about the home
#     folder — only if the home folder is its own btrfs subvolume. If it is
#     not, the service changes NOTHING and `aq snapshot status` says why.
#
#     ⚠️ YOUR FILES ONLY. The operating system already rolls back with bootc.
#     ⚠️ NOT A BACKUP: a snapshot lives on the same disk as the files.
#     ⚠️ No snapper config is baked in (a config names one machine's disk);
#     the step fails the build if one appears.
#
#     Nothing here touches the kernel, so it sits before step 8. See
#     docs/restart/snapshots.md.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/85-snapshots.sh

# 7p. Edit Mode, Play Mode and Normal — one click each (2026-12-18). Three
#     app-grid icons and `aq mode edit|play|normal|status`: performance power
#     profile, Do Not Disturb, our background jobs held, no automatic suspend,
#     and Normal puts every setting back exactly. "Play Mode", not "Game Mode",
#     because Game Mode is already Steam on the whole screen (7f). Plain files
#     from step 50; this step checks them and runs tests/test-modes*.
#     Guide: docs/restart/modes.md
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/86-modes.sh

# 7q. Pro media and colour (2026-12-18). Proves the professional codecs are
#     really in the finished ffmpeg and GStreamer (ProRes, DNxHR, NVENC,
#     VA-API…), adds the picture maker for RED .R3D clips in Files and the
#     colour-profile tools (colord, ArgyllCMS) — and reads every piece back.
#     Nothing here touches the kernel; it sits after 7n only so the numbers
#     read in folder order. See docs/restart/pro-media.md and colour.md.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/87-pro-media-colour.sh

# 8. The boot path: the Aquarius splash screen, the name in the boot menu, the
#    text login banners, and then a rebuild of the boot ramdisk so that all of
#    it is really used.
#
#    ⚠️ THIS STEP MUST STAY AFTER STEP 5.8, AND DO NOT REORDER IT.
#    It rebuilds the boot ramdisk, and a boot ramdisk is built for one exact
#    kernel version. Step 5.8 sometimes REPLACES this image's kernel (the
#    ready-made modules only work with the kernel they were compiled against).
#    Run this before that and the image ends up with a ramdisk for a kernel that
#    no longer exists — an image that builds, publishes, and then will not start.
#    The file's own header explains it at length.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=accent-build,source=/out,target=/ctx-accent \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    /ctx/build_files/80-boot-branding.sh

# 8b. What's New (2026-12-18). Writes this image's release notes — the recent
#     changes, handed in by `just build` as AQ_RELEASE_NOTES (empty with no git
#     history: the notes then say "notes unavailable") — to
#     /usr/share/aquarius/release-notes.json, and checks the What's New window,
#     its menu entry, its notification timer and `aq update notes`.
#
#     ⚠️ KEEP THIS NEAR THE END. AQ_RELEASE_NOTES changes with every commit, and
#     every step after the ARG line is redone when it changes. Here, that is
#     only this step and the cleanup. After step 7 (image-info.json) and step 5
#     (its files).
ARG AQ_RELEASE_NOTES=
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    AQ_RELEASE_NOTES="${AQ_RELEASE_NOTES}" /ctx/build_files/77-update-notes.sh

# 9. Cleanup. Every temporary file the build made is swept up.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build_files/90-cleanup.sh

# ------------------------------------------------------------------------------
# The final check
# ------------------------------------------------------------------------------
# `bootc container lint` is Fedora's own inspection of a bootable image: it
# looks for the mistakes that produce an image which builds happily and then
# will not boot. If this fails, do not publish the image.
RUN bootc container lint
