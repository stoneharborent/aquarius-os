#!/usr/bin/bash
# ==============================================================================
# STEP 4 — The desktop: a short list of GNOME, chosen on purpose
# ==============================================================================
# WHY GNOME IS HERE AT ALL
#
# ⚠️ THIS ANSWER CHANGED ON 15 SEPTEMBER 2026. GNOME used to be the FALLBACK:
# a complete, stock desktop installed beside our own, so that a bad night's
# work on the Aquarius Session could never leave Royce with a machine he could
# not log into.
#
# There is no "ours" any more. Royce retired the Aquarius Session and asked for
# GNOME and KDE Plasma side by side, so he could use each one for real and pick
# (../docs/decision-2026-09-15-two-desktops.md).
#
# ⚠️ AND ON 19 OCTOBER 2026 HE PICKED. GNOME is THE desktop — the only one:
#
#     "Remove the first login screen where you can choose the desktop version
#      and just go full GNOME. That way on startup we go straight into GNOME
#      login."
#
# KDE Plasma (step 4b, build_files/41-kde-desktop.sh) left the image that day.
# The login screen offers GNOME and nothing else, with no session button; the
# end of this file checks that. Decision record:
# ../docs/decision-2026-10-19-gnome-only-and-open-drives.md.
#
# WHY THIS IS A LIST AND NOT `dnf group install "GNOME Desktop"`
#
# Because the group is enormous and most of it is not for this machine. It
# includes a mail client, a calendar, a chat app, a music player, a photo
# manager, a maps app, a weather app, and a games collection. On a machine whose
# job is editing video, every one of those is something to uninstall, something
# to update, and something to look at in the app grid and wonder about.
#
# So this is a hand-written list. The rule for adding to it: does the machine
# fail at something a person will actually do without this? A file manager and
# a terminal pass that test. A weather app does not.
#
# ⚠️ WHAT IS DELIBERATELY MISSING, so nobody thinks it was forgotten:
#
#   printing and scanning       Not on this machine's job list. It is one
#                               `dnf install cups` away for anyone who needs it,
#                               and CUPS pulls in a surprising amount.
#   gnome-initial-setup         The welcome wizard. The installer already asks
#                               for a name and password; running a second wizard
#                               that asks similar questions reads as a bug.
#   evolution, geary, contacts, calendar, maps, weather, photos, music, games,
#   gnome-boxes, gnome-connections, simple-scan, rhythmbox, totem
#                               All in the GNOME group. None of them are why
#                               anybody would install this operating system.
#   a shell theme               Deliberately never. See 50-aquarius-desktop.sh.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

# ------------------------------------------------------------------------------
# The desktop itself
# ------------------------------------------------------------------------------
# gnome-shell is the desktop: the top bar, the overview, the app grid, the
# notifications. mutter underneath it is the compositor — the thing that
# actually draws windows on the screen. gnome-session-wayland-session is the
# small file that tells the login screen "there is a GNOME session here, and
# here is how to start it"; without it GDM shows a login screen with nothing to
# log into.
#
# The last three are AquariusOS's desktop-identity defaults (Phase R5,
# 2026-09-05). They are GNOME's own themes, named on purpose so the defaults in
# zz1-aquarius-10-look.gschema.override have a real theme to point at and the
# CI check that reads those settings back can never pass over a missing file:
#   adwaita-icon-theme        the app icons  (icon-theme='Adwaita')
#   adwaita-cursor-theme      the pointer    (cursor-theme='Adwaita')
#   sound-theme-freedesktop   the sounds     (org.gnome.desktop.sound
#                             theme-name='freedesktop')
# Why these and not a bespoke set: docs/restart/desktop-identity.md.
say "GNOME Shell"
aq_dnf install \
    gnome-shell \
    mutter \
    gnome-session-wayland-session \
    gnome-settings-daemon \
    gnome-menus \
    gsettings-desktop-schemas \
    adwaita-icon-theme \
    adwaita-cursor-theme \
    sound-theme-freedesktop

# ------------------------------------------------------------------------------
# The password keyring: oo7, and ONLY oo7  (Fedora 45, decided 2026-11-25)
# ------------------------------------------------------------------------------
# WHAT A "KEYRING" IS. A locked box in your home folder where programs keep the
# passwords you told them to remember: Wi-Fi passwords, Firefox and Chrome
# logins, GSConnect's pairing with your phone, the secrets Flatpak apps keep.
# Programs reach it by one shared name, org.freedesktop.secrets. Your login
# password is also the box's key, so logging in unlocks it and you are never
# asked a second time.
#
# ⚠️ WHAT CHANGED. Up to Fedora 44 the program behind that name was
# gnome-keyring, and this list installed it by name. Fedora 45 replaced it with
# a new program, oo7 (pronounced "double-oh-seven"), for every desktop. Royce
# chose to follow Fedora (2026-11-25): one keyring, the same one every other
# Fedora 45 machine runs, so its bugs are found by other people first.
#
# We do NOT keep gnome-keyring "just in case". With both installed, BOTH start
# at login and both try to own org.freedesktop.secrets. Whichever wins the race
# gets your passwords that day; the next day the other one might win and your
# Wi-Fi password looks forgotten. CI fails the build if gnome-keyring is in the
# image at all.
#
# The four pieces, named on purpose even though GDM and the file-picker portal
# would drag most of them in anyway — so that nobody can remove them by
# accident and so the list says what the machine relies on:
#   oo7-daemon   the keyring itself.
#   pam_oo7      the small login piece. When you type your password at the login
#                screen, it hands that password to oo7 so the box opens. (GDM 51
#                requires it; the rules that call it are GDM's own, in
#                /usr/lib/pam.d/gdm-password — we do not edit them.)
#   oo7-portal   how Flatpak apps (which cannot see the keyring directly) get
#                their own small secret. GNOME's settings already prefer it.
#   gcr          provides gcr-ssh-agent, which remembers your SSH key passphrase
#                for the `ssh` and `git` commands. gnome-keyring used to do this
#                job too; oo7 does not, so gcr-ssh-agent takes it over.
#
# PEOPLE COMING FROM FEDORA 44 keep their passwords. oo7 finds gnome-keyring's
# old files in ~/.local/share/keyrings/ at the first login, opens them with the
# password you just typed, and copies their contents into its own folder,
# ~/.local/share/keyrings/v1/. It never deletes the old files; it only drops a
# small "<name>.keyring.migrated" marker beside each one so it does not copy it
# twice. (A keyring whose password is NOT your login password is copied the
# first time you unlock it, when a program asks.) Full story, and how to check:
# docs/restart/login.md, "The password keyring".
say "The password keyring (oo7) and the SSH agent"
aq_dnf install \
    oo7-daemon \
    pam_oo7 \
    oo7-portal \
    gcr

# WHO STARTS THEM. Neither oo7 nor the SSH agent is switched on by itself. On
# Fedora 45 it is GNOME's own login sequence that starts both: the file
# /usr/lib/systemd/user/gnome-session-services.target (part of gnome-session)
# says "Wants=oo7-daemon.service" and "Wants=gcr-ssh-agent.socket", so both
# come up every time you log in to GNOME. We follow Fedora and add nothing; the
# checks at the end of this file read those two lines back, so if a future
# GNOME stops starting them the build says so instead of a person finding out
# when Wi-Fi forgets its password.
#
# ⚠️ GAME MODE IS NOT A GNOME SESSION, so nothing there starts oo7. That is
# Fedora's behaviour too, and on purpose (oo7's authors want the session, not
# the first program that asks, to start it: github.com/linux-credentials/oo7
# issue 603). In practice: on an account that "lingers" (`aq game status`
# says), oo7 started by the desktop keeps running, unlocked, across the switch
# into Game Mode, and Game Mode uses it. Straight after a cold boot into Game
# Mode (the handheld), or on an account that does not linger, there is no
# keyring until you visit the desktop. Gnome-keyring's Game Mode was not much
# better: it started, but locked, because the password-free login has no
# password to open it with.
#
# The SSH agent costs nothing until it is used: systemd only listens on a
# socket (a named "door", /run/user/<you>/gcr/ssh) and starts the agent the
# first time `ssh` knocks. The socket also tells the desktop where the door is
# (it sets SSH_AUTH_SOCK), which is how `ssh` finds it.

# ------------------------------------------------------------------------------
# Settings and system tools
# ------------------------------------------------------------------------------
# gnome-control-center is the Settings app — including the About page that the
# next step brands. gnome-tweaks is where a person finds the settings GNOME
# hides, and a person who likes to adjust things needs it on day one.
say "Settings and system tools"
aq_dnf install \
    gnome-control-center \
    gnome-tweaks \
    gnome-disk-utility \
    gnome-system-monitor \
    gnome-logs \
    dconf \
    dconf-editor \
    glib2

# ------------------------------------------------------------------------------
# Files, and the things files open in
# ------------------------------------------------------------------------------
# nautilus is the file manager. nautilus-python is what lets us add the "Make
# Editor-Ready" item to its right-click menu further down the build — without
# it the extension is a file nothing reads.
#
# gvfs is the piece that makes drives, phones, cameras and network shares appear
# in the sidebar. Each -something package is one kind of thing it can mount, and
# leaving one out means that kind silently does not appear:
#   -mtp        Android phones
#   -gphoto2    cameras plugged in over USB
#   -smb        Windows / NAS shares
#   -afc        iPhones and iPads
#
# (gvfs-archive — "open a .zip as if it were a folder" — used to be in this
# list. GNOME removed that part from gvfs in version 1.61, and on Fedora 45 the
# package no longer exists: plain gvfs now "obsoletes" it, which is packaging
# language for "replaces it with nothing". ZIP and other archives are still
# opened and extracted by File Roller, below, which is what AquariusOS's own
# ZIP flow uses — see docs/restart/zip-extraction.md. Removed 2026-11-25.)
#
# sushi is Quick Look: select a file in Files, press Space, and a preview
# window opens (photos, video, audio, PDFs, text, fonts). Press Space or Esc to
# close it, the arrow keys to move to the next file. Files does not draw the
# preview itself: it asks whichever program owns the D-Bus name
# org.gnome.NautilusPreviewer, and sushi is GNOME's owner of that name.
# Without it, Space in Files silently does nothing (FEATURES 034, 2026-12-16).
# Guide: docs/restart/quick-look.md.
say "Files, drives and phones"
aq_dnf install \
    nautilus \
    nautilus-python \
    gvfs \
    gvfs-mtp \
    gvfs-gphoto2 \
    gvfs-smb \
    gvfs-afc \
    gvfs-nfs \
    file-roller \
    file-roller-nautilus \
    sushi

# xdg-utils gives xdg-open, xdg-mime and xdg-settings: how an app asks "open
# this link or file in whatever the person uses". Nothing else pulls it in.
# Without it every link clicked in Claude Desktop (and other Chromium/Electron
# apps) failed with "failed to execvp: xdg-open" (bench, 2026-12-15). Our own
# ZIP extractor, Resolve browser helper, Resolve installer and aq-ingest use it
# too. In the image, not layered: a layered package stops `bootc upgrade`.
say "Opening links and files in the right app (xdg-utils)"
aq_dnf install \
    xdg-utils

# Work around the GTK window-icon crash seen when closing Files merge dialogs.
# Both app-menu launch and D-Bus activation must use the same launcher.
# Keep Fedora's translated entries and actions. See docs/restart/files-crash.md.
say "Protecting Files from the GTK window-icon crash"
install -Dm755 /ctx/system_files/usr/libexec/aquarius-files /usr/libexec/aquarius-files
python3 /ctx/build_files/wire-files-launchers.py \
    /usr/share/applications/org.gnome.Nautilus.desktop \
    /usr/share/dbus-1/services/org.gnome.Nautilus.service
cmp /ctx/system_files/usr/libexec/aquarius-files /usr/libexec/aquarius-files
test -x /usr/libexec/aquarius-files
python3 /ctx/tests/test-files-launchers.py

# ------------------------------------------------------------------------------
# The small handful of apps
# ------------------------------------------------------------------------------
# ptyxis is Fedora's terminal (it replaced GNOME Terminal as the default in
# Fedora 42 and it is container-aware, which matters on a machine built around
# toolbox and distrobox). loupe is the image viewer, papers the PDF reader —
# both are the current GNOME apps, renamed from Eye of GNOME and Evince.
say "The small handful of apps"
aq_dnf install \
    ptyxis \
    loupe \
    papers \
    gnome-text-editor \
    gnome-calculator \
    gnome-characters \
    gnome-font-viewer \
    baobab

# ------------------------------------------------------------------------------
# The English language pack — and why a missing one BROKE AN UPDATE
# ------------------------------------------------------------------------------
# ⚠️ THIS IS THE 2026-09-04 BENCH FAULT. READ IT BEFORE REMOVING THIS.
#
# On the bench, GNOME noticed that the English language pack was not installed
# and offered — politely, in a notification — to add it. Royce said yes. GNOME
# handed the job to rpm-ostree, which added the package as a LAYER on top of the
# operating system image.
#
# On an image-based system like this one, a layered package is a modification of
# the deployment, and `bootc upgrade` refuses to touch a deployment that has
# been modified. So the machine stopped being able to update itself, and the
# message it gave — "Deployment contains local rpm-ostree modifications" — says
# nothing at all about a language pack.
#
# The fix is not to teach people that message. It is to make GNOME never ask:
# ship the language pack in the image, where it belongs.
#
#   langpacks-en       the meta-package GNOME's prompt is asking for. It pulls
#                      in the translations, the spell-checking dictionary and
#                      the locale data for English.
#   langpacks-core-en  the small half of the same thing — the locale itself.
#                      Named separately because it is a separate package and
#                      "it comes in as a dependency" is exactly the kind of
#                      accident this repository asks for by name instead.
#
# The recovery for a machine already in this state is in
# docs/restart/bench-rebase.md, under "The update refuses to run".
say "The English language pack (so GNOME never offers to layer it)"
aq_dnf install \
    langpacks-en \
    langpacks-core-en

# GNOME Software owns OS-image, Flatpak and firmware updates (2026-10-18).
# Ship the image backend in the base so this does not require a local layer.
# The DNF5 backend otherwise advertises individual RPM updates and tries to
# write /usr/lib/sysimage/libdnf5/offline on the read-only host. Step 90 removes
# the incompatible RPM backends after all package installation has finished.
# Keep the existing polkit policy: this does not grant password-free upgrades.
say "The app store and OS-image update backend"
aq_dnf install gnome-software gnome-software-rpm-ostree

# Firefox from Fedora's own package for now. A Flatpak Firefox is arguably the
# better long-term answer (faster updates, better sandbox) but it cannot be
# preinstalled into an image — Flatpaks install onto the machine, not into the
# picture of it. Revisit in R3 with the rest of the creator apps.
say "A web browser"
aq_dnf install firefox

# ------------------------------------------------------------------------------
# Extensions
# ------------------------------------------------------------------------------
# Four, all packaged by Fedora, none downloaded from the internet at build time.
#
#   dash-to-dock          the dock along the bottom of the screen. GNOME's own
#                         dash only exists inside the overview; Royce wants a
#                         dock on the desktop the way macOS has one.
#   appindicator          lets older apps put an icon in the top bar. Without
#                         it several creator tools lose their tray icon entirely.
#   caffeine              stops the screen sleeping. On a machine that exports
#                         video for an hour at a time this is not a nicety.
#   gsconnect             phone pairing: notifications, file send, clipboard.
#
# ⚠️ THIS IS A CHANGE FROM THE BAZZITE LINE, AND A SIMPLIFICATION.
# On Bazzite we downloaded a specific Dash to Dock release as a tarball,
# checked its fingerprint and compiled it, because Bazzite did not package it.
# Fedora 44 does package it — version 105, which declares support for GNOME
# Shell 50, which is what Fedora 44 ships — and the package puts its settings
# description in /usr/share/glib-2.0/schemas where our defaults need it. So the
# whole download-and-compile step is gone. If you go looking for
# build_files/gnome-extensions.sh, that is why it no longer exists.
#
# Also gone with Bazzite: hotedge, logomenu, add-to-steam, restartto and
# bazaar-integration. Those are packaged by Universal Blue, not by Fedora, and
# none of them exist here. The one that is a real loss is Logo Menu — the
# AquariusOS mark in the top-left corner. Getting it back is an R2 job; the OS
# still carries its identity in the About page, the login screen, the wallpaper
# and os-release.
say "GNOME Shell extensions"
aq_dnf install \
    gnome-shell-extension-dash-to-dock \
    gnome-shell-extension-appindicator \
    gnome-shell-extension-caffeine \
    gnome-shell-extension-gsconnect

# ------------------------------------------------------------------------------
# Turn the login screen on
# ------------------------------------------------------------------------------
# Two separate things, and forgetting either one gives a machine that boots to a
# black screen or a text prompt:
#
#   set-default graphical.target   "when you start, go all the way to a desktop"
#   enable gdm                     "and the way you get there is GDM"
#
# ⚠️ AND A THIRD THING SINCE 15 SEPTEMBER 2026, BECAUSE THE FIRST TWO WERE NOT
# ENOUGH. Read this before removing either line below.
#
# `systemctl enable gdm.service` creates exactly one thing: the link
#
#     /etc/systemd/system/display-manager.service -> .../gdm.service
#
# which is how this computer says "the login screen here is GDM". That is what
# starts it, and it lives in /etc — which belongs to the MACHINE, not to the
# image. Every update merges the machine's own /etc onto the new image's, so a
# change somebody made by hand is kept forever.
#
# On the bench that afternoon, the machine's /etc still had that link pointing
# at greetd.service from a summer test of our old login screen. The merge kept
# it, as designed. greetd is not in this image any more, so the link named a
# service that does not exist, nothing else asked for GDM, and the computer
# booted to a text prompt with no login screen.
#
# So GDM is now switched on the same way as everything else of ours: with a
# link shipped in /usr, which is replaced whole at every update and which
# nothing local can edit. Both lines are needed and they do different jobs:
#
#   the /etc alias (systemctl enable)  NAMES the login screen. `systemctl` reads
#                                      it to answer "which one is this", and
#                                      aquarius-boot-hold and
#                                      aquarius-gdm-display say
#                                      Before=display-manager.service, which
#                                      needs this name to point somewhere real.
#   the /usr link (below)              STARTS it. graphical.target wants
#                                      gdm.service because the image says so,
#                                      whatever /etc has drifted to.
#
# The third piece of the same fix is aquarius-login-screen-alias.service, which
# repairs a drifted /etc alias once per boot. See docs/restart/login.md,
# "Booted to a text console, no login screen", and the note beside
# aq_unit_is_on_from_usr in aq-lib.sh.
say "Making the machine boot to a desktop"
systemctl set-default graphical.target
systemctl enable gdm.service
mkdir -p /usr/lib/systemd/system/graphical.target.wants
ln -sfn ../gdm.service /usr/lib/systemd/system/graphical.target.wants/gdm.service

# ------------------------------------------------------------------------------
# Check the desktop is really in there
# ------------------------------------------------------------------------------
say "Checking the desktop"

aq_installed \
    gnome-shell \
    mutter \
    gnome-session-wayland-session \
    gnome-control-center \
    gnome-tweaks \
    nautilus \
    nautilus-python \
    gvfs \
    gvfs-mtp \
    gvfs-gphoto2 \
    gvfs-smb \
    gvfs-afc \
    gvfs-nfs \
    file-roller \
    file-roller-nautilus \
    xdg-utils \
    sushi \
    ptyxis \
    loupe \
    papers \
    gnome-text-editor \
    gnome-calculator \
    gnome-software \
    firefox \
    gnome-shell-extension-dash-to-dock \
    gnome-shell-extension-appindicator \
    gnome-shell-extension-caffeine \
    gnome-shell-extension-gsconnect \
    langpacks-en \
    langpacks-core-en \
    gdm \
    dconf \
    glib2 \
    adwaita-icon-theme \
    adwaita-cursor-theme \
    sound-theme-freedesktop

# The two commands the later steps depend on. glib-compile-schemas belongs to
# glib2 (not glib2-devel — a trap worth knowing) and without it none of the
# AquariusOS defaults in the next step can be applied.
for cmd in gnome-shell gsettings glib-compile-schemas dconf; do
    if aq_have "${cmd}"; then ok "${cmd} is on the path"; else bad "${cmd} is missing"; fi
done

# By full path: aquarius-extract-zip runs /usr/bin/xdg-open, not "xdg-open".
for aq_xdg in /usr/bin/xdg-open /usr/bin/xdg-mime /usr/bin/xdg-settings; do
    if [ -x "${aq_xdg}" ]; then ok "${aq_xdg} is there"; else bad "${aq_xdg} is missing — links and files would not open"; fi
done

echo "This image has: $(gnome-shell --version)"

# ------------------------------------------------------------------------------
# Quick Look: Space in Files must reach exactly one previewer
# ------------------------------------------------------------------------------
# D-Bus starts a program by name from a ".service" file. If no file claims
# org.gnome.NautilusPreviewer, Space does nothing. If two files claim it (say, a
# second previewer arrives one day), which one starts is a coin toss. So: exactly
# one, and the program it names must really be in the image.
say "Checking Quick Look (Space in Files)"
AQ_QL_NAME="org.gnome.NautilusPreviewer"
mapfile -t AQ_QL_FILES < <(grep -lx "Name=${AQ_QL_NAME}" /usr/share/dbus-1/services/*.service 2> /dev/null)
if [ "${#AQ_QL_FILES[@]}" -eq 1 ]; then
    ok "one D-Bus service answers Space in Files: ${AQ_QL_FILES[0]}"
    AQ_QL_EXEC=$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "${AQ_QL_FILES[0]}")
    if [ -n "${AQ_QL_EXEC}" ] && [ -x "${AQ_QL_EXEC}" ]; then
        ok "and the program it starts exists: ${AQ_QL_EXEC}"
    else
        bad "${AQ_QL_FILES[0]} starts '${AQ_QL_EXEC}', which is not an executable in this image — Space in Files would do nothing"
    fi
    case "$(rpm -qf "${AQ_QL_FILES[0]}" 2> /dev/null)" in
        sushi-*) ok "it belongs to $(rpm -q sushi)" ;;
        *) bad "${AQ_QL_FILES[0]} does not belong to sushi ($(rpm -qf "${AQ_QL_FILES[0]}" 2> /dev/null)) — something else has taken over Space in Files" ;;
    esac
elif [ "${#AQ_QL_FILES[@]}" -eq 0 ]; then
    bad "nothing claims ${AQ_QL_NAME} — pressing Space in Files would do nothing (is sushi installed?)"
else
    bad "${#AQ_QL_FILES[@]} D-Bus services claim ${AQ_QL_NAME} (${AQ_QL_FILES[*]}) — which preview opens on Space would be random"
fi

# ------------------------------------------------------------------------------
# GNOME Software's image, application and firmware backends must all exist.
# ------------------------------------------------------------------------------
if rpm -q gnome-software-rpm-ostree > /dev/null 2>&1; then
    ok "GNOME Software's image-update package is installed"
else
    bad "GNOME Software's image-update package is missing"
fi
for aq_backend in rpm-ostree flatpak fwupd; do
    aq_plugin="$(find /usr/lib64/gnome-software -name "libgs_plugin_${aq_backend}.so" -print -quit 2>/dev/null || true)"
    if [ -n "${aq_plugin}" ]; then
        ok "GNOME Software has its ${aq_backend} backend"
    else
        bad "GNOME Software is missing its ${aq_backend} backend"
    fi
done

# ------------------------------------------------------------------------------
# The password keyring is oo7, alone, and GNOME starts it (and the SSH agent).
# ------------------------------------------------------------------------------
# Read back out of the image, not assumed from the install list above: a
# package installed by a LATER step could still drag gnome-keyring back in, so
# CI repeats the "is gnome-keyring here?" part on the finished image.
say "Checking the password keyring is oo7, and only oo7"
aq_installed oo7-daemon pam_oo7 oo7-portal gcr
for aq_gk in gnome-keyring gnome-keyring-pam; do
    if rpm -q "${aq_gk}" > /dev/null 2>&1; then
        bad "${aq_gk} is installed — it would fight oo7 for every saved password at login. Pulled in by: $(rpm -q --whatrequires "${aq_gk}" 2> /dev/null | tr '\n' ' ')"
    else
        ok "${aq_gk} is not in the image"
    fi
done
for aq_f in /usr/bin/gnome-keyring-daemon /usr/lib64/security/pam_gnome_keyring.so; do
    if [ -e "${aq_f}" ]; then bad "${aq_f} is in the image"; else ok "no ${aq_f}"; fi
done
# The login piece: GDM's own rules must call pam_oo7 when you type your
# password (auth), when the session opens (session — this is what hands the
# password over) and when you change your password (password — this keeps the
# keyring's lock in step with your login password).
for aq_stack in auth session password; do
    aq_file_has /usr/lib/pam.d/gdm-password "^-?${aq_stack}[[:space:]]+optional[[:space:]]+pam_oo7\.so" \
        "the login screen's ${aq_stack} rules call pam_oo7"
done
if [ -e /usr/lib64/security/pam_oo7.so ]; then
    ok "/usr/lib64/security/pam_oo7.so is on disk, so those rules have something to load"
else
    bad "/usr/lib64/security/pam_oo7.so is missing — the keyring would never unlock at login"
fi
# Who starts them: GNOME's login sequence. Each Wants= line is checked on its
# own, and each one must point at a unit file that really exists.
AQ_GS_SERVICES=/usr/lib/systemd/user/gnome-session-services.target
aq_file_has "${AQ_GS_SERVICES}" '^Wants=oo7-daemon\.service$' \
    "logging in to GNOME starts oo7"
aq_file_has "${AQ_GS_SERVICES}" '^Wants=gcr-ssh-agent\.socket$' \
    "logging in to GNOME starts the SSH agent's socket"
for aq_unit in oo7-daemon.service gcr-ssh-agent.socket gcr-ssh-agent.service; do
    if [ -r "/usr/lib/systemd/user/${aq_unit}" ]; then
        ok "${aq_unit} exists"
    else
        bad "/usr/lib/systemd/user/${aq_unit} is missing"
    fi
done

# The session file GDM reads. If this is missing the login screen appears and
# offers nothing to log in to — a symptom that looks like a broken graphics
# driver and is not.
AQ_SESSION_FILE="/usr/share/wayland-sessions/gnome.desktop"
if [ -r "${AQ_SESSION_FILE}" ]; then
    ok "$(basename "${AQ_SESSION_FILE}") is installed — GDM has a session to offer"
else
    bad "${AQ_SESSION_FILE} is missing — the login screen would have nothing to log into"
fi
echo "Sessions GDM can offer:"
ls -l /usr/share/wayland-sessions/ /usr/share/xsessions/ 2> /dev/null || true

# Boot target and login screen, read back rather than assumed.
AQ_DEFAULT_TARGET="$(systemctl get-default)"
if [ "${AQ_DEFAULT_TARGET}" = "graphical.target" ]; then
    ok "the machine boots to a desktop (default target is graphical.target)"
else
    bad "default target is '${AQ_DEFAULT_TARGET}' — this machine would boot to a text prompt"
fi

if systemctl is-enabled gdm.service > /dev/null 2>&1; then
    ok "GDM is switched on"
else
    bad "GDM is not switched on — nothing would draw a login screen"
fi

# ⚠️ THE 2026-09-15 FIX, READ BACK OUT OF THE FINISHED IMAGE.
#
# 1. GDM is wanted from /usr, so an update always restores it and no local
#    change to /etc can lose it. The helper also checks that NOTHING switches
#    gdm on through /etc/systemd/system/graphical.target.wants/ — `systemctl
#    enable gdm` does not create that (gdm.service has no WantedBy=, only
#    Alias=display-manager.service), so this passes, and if some future step
#    starts creating it the helper will say so.
aq_unit_is_on_from_usr gdm.service \
    "the login screen starts because the image says so, whatever /etc says"

# 2. And the name still points at GDM. At build time this link lives at
#    /etc/systemd/system/display-manager.service — the image's copy of it,
#    which the packaging tool moves to /usr/etc when it seals the image, and
#    which every machine then merges its own /etc onto. readlink -f follows the
#    whole chain and prints where it really ends up.
AQ_DM_ALIAS="/etc/systemd/system/display-manager.service"
AQ_DM_TARGET="$(readlink -f "${AQ_DM_ALIAS}" 2> /dev/null || true)"
echo "  ${AQ_DM_ALIAS} -> ${AQ_DM_TARGET:-(nothing)}"
case "${AQ_DM_TARGET}" in
    */gdm.service) ok "'the login screen' on this image means GDM" ;;
    "") bad "${AQ_DM_ALIAS} is missing or points at nothing — 'systemctl enable gdm' did not do its job" ;;
    *) bad "${AQ_DM_ALIAS} points at ${AQ_DM_TARGET}, which is not GDM" ;;
esac

# All four extensions have to be where GNOME looks for them, under their own
# id. A package can install fine and put its files somewhere GNOME does not
# read, and the symptom is an extension that is simply absent with no error.
say "Checking the extensions are where GNOME looks"
for uuid in \
    dash-to-dock@micxgx.gmail.com \
    appindicatorsupport@rgcjonas.gmail.com \
    caffeine@patapon.info \
    gsconnect@andyholmes.github.io; do
    d="/usr/share/gnome-shell/extensions/${uuid}"
    if [ -r "${d}/metadata.json" ]; then
        ok "${uuid}"
    else
        bad "${uuid} is not installed at ${d}"
    fi
done

# Every add-on has to declare support for THIS GNOME Shell or the shell refuses
# to load it — silently, with no dock and no error message anywhere. This used
# to check Dash to Dock alone; since 2026-11-25 (the Fedora 45 / GNOME 51
# preparation) it checks every add-on in the image. The helper, and why it
# matters, is in aq-lib.sh. Step 90 runs it again at the very end, after the
# later steps have added xremap's add-on and our own.
say "Checking every add-on works with this GNOME Shell"
aq_check_extensions_fit_this_gnome

# Our dock defaults need the dock's settings description installed system-wide.
# If the extension keeps a private copy instead, the private copy wins and every
# AquariusOS dock default is ignored.
AQ_D2D_SCHEMA="/usr/share/glib-2.0/schemas/org.gnome.shell.extensions.dash-to-dock.gschema.xml"
if [ -r "${AQ_D2D_SCHEMA}" ]; then
    ok "the dock's settings description is installed system-wide"
else
    bad "${AQ_D2D_SCHEMA} is missing — our dock defaults would have nothing to attach to"
fi
if [ -e "/usr/share/gnome-shell/extensions/dash-to-dock@micxgx.gmail.com/schemas/gschemas.compiled" ]; then
    bad "the dock keeps a private settings copy — it would override every AquariusOS dock default"
else
    ok "the dock has no private settings copy (correct — ours win)"
fi

# ------------------------------------------------------------------------------
# The desktop-identity themes point at folders that really exist
# ------------------------------------------------------------------------------
# The defaults in zz1-aquarius-10-look name a cursor theme, an icon theme and a
# sound theme. A theme is a NAMED FOLDER on disk; if the folder is missing,
# GNOME falls back to something else without a word, and the setting looks like
# it did nothing. So check the folders, not just the packages.
say "Checking the cursor, icon and sound themes are on disk"
for aq_theme_dir in \
    /usr/share/icons/Adwaita \
    /usr/share/icons/Adwaita/cursors \
    /usr/share/sounds/freedesktop; do
    if [ -d "${aq_theme_dir}" ]; then
        ok "${aq_theme_dir} exists"
    else
        bad "${aq_theme_dir} is missing — a desktop-identity default would silently fall back"
    fi
done

# ------------------------------------------------------------------------------
# Which desktop a brand-new person lands in: GNOME, the only one
# ------------------------------------------------------------------------------
# GDM remembers, per person, which session they last logged into. It keeps that
# in AccountsService, one small file per account under /var/lib/AccountsService.
# A brand-new account has no such file yet, and what fills it in the first time
# is a TEMPLATE at /usr/share/accountsservice/user-templates/standard.
#
# Since 2026-10-19 GNOME is the only desktop, so this is less a choice than a
# statement of fact — but it is written down so that a brand-new account never
# depends on GDM's own guess. (This block lived in the KDE step, 41, from
# 2026-09-15 to 2026-10-19, when GNOME was the default of two.)
#
# Accounts that already exist and last used KDE Plasma are pointed at GNOME at
# every boot by /usr/libexec/aquarius-login-mode, before the login screen
# starts — see that file's step 0.
say "GNOME is the desktop a brand-new account lands in"
AQ_TEMPLATE_DIR="/usr/share/accountsservice/user-templates"
AQ_TEMPLATE="${AQ_TEMPLATE_DIR}/standard"
if [ -r "${AQ_TEMPLATE}" ] && grep -Eq '^[[:space:]]*Session[[:space:]]*=[[:space:]]*gnome[[:space:]]*$' "${AQ_TEMPLATE}"; then
    echo "  ${AQ_TEMPLATE} already names GNOME — leaving it alone:"
    sed 's/^/       /' "${AQ_TEMPLATE}"
else
    mkdir -p "${AQ_TEMPLATE_DIR}"
    cat > "${AQ_TEMPLATE}" << 'AQ_TEMPLATE_EOF'
# AquariusOS — what a brand-new account starts in.
#
# AccountsService copies this into /var/lib/AccountsService/users/<name> the
# first time somebody logs in, and GDM reads it to decide which session to
# start. Since 2026-10-19 AquariusOS has one desktop, GNOME, and this says so.
#
# Session=gnome  means the GNOME Wayland session (/usr/share/wayland-sessions/
# gnome.desktop).
[User]
Session=gnome
XSession=
SystemAccount=false
AQ_TEMPLATE_EOF
fi
aq_file_has "${AQ_TEMPLATE}" '^Session=gnome$' \
    "a brand-new account is given GNOME to start in"
if [ -r /usr/share/wayland-sessions/gnome.desktop ]; then
    ok "and /usr/share/wayland-sessions/gnome.desktop really exists"
else
    bad "the template names gnome, but /usr/share/wayland-sessions/gnome.desktop is not in this image"
fi

# ------------------------------------------------------------------------------
# One desktop, one login screen — and nothing that would bring a choice back
# ------------------------------------------------------------------------------
# GDM shows a session button under the password box only when it has more than
# one session to list. This step is where the desktop is installed, so this is
# where we prove nothing else crept in as somebody's dependency. (Game Mode's
# session arrives later, in step 71, which takes it off the menu and checks the
# whole list again.)
say "GNOME is the only desktop, and GDM the only login screen"
for aq_forbidden in plasma-workspace plasma-desktop kwin sddm lightdm greetd; do
    if rpm -q "${aq_forbidden}" > /dev/null 2>&1; then
        bad "${aq_forbidden} is installed — AquariusOS is GNOME only since 2026-10-19, with GDM as its one login screen. Pulled in by: $(rpm -q --whatrequires "${aq_forbidden}" 2> /dev/null | tr '\n' ' ')"
    else
        ok "${aq_forbidden} is not in the image"
    fi
done
for aq_gone in /usr/share/wayland-sessions/plasma.desktop \
    /usr/share/xsessions/plasmax11.desktop \
    /usr/share/wayland-sessions/aquarius.desktop; do
    if [ -e "${aq_gone}" ]; then
        bad "${aq_gone} is in the image — the login screen would offer a desktop that is not supposed to be here"
    else
        ok "no $(basename "${aq_gone}") at the login screen"
    fi
done
# Anything else a GNOME package brought along (a "GNOME Classic", say) is kept
# but taken off the menu, for the same reason as Game Mode's session.
aq_hide_extra_login_sessions
aq_check_login_offers_only_gnome

aq_finish "The GNOME desktop"
