#!/usr/bin/bash
# ==============================================================================
# Shared helpers for the AquariusOS build scripts
# ==============================================================================
# Every numbered script in this folder starts by reading this file. It exists so
# that all of them fail the same way, log the same way, and check their work the
# same way — and so that "did that actually happen?" is one word instead of five
# lines copied around.
#
# Nothing here is clever. It is a heading printer, a failure counter, and two
# words for pass and fail.
#
# THE ONE RULE THIS FILE ENCODES
#
#   Trust content, never timestamps.
#
# We learned this the hard way on 2026-08-31: a build step checked whether a
# file was NEWER than another to decide whether it had done its job. That works
# on a normal computer and is meaningless here, because the tool that packages a
# bootable image flattens every file's clock to the same value. The check passed
# forever, including when the step had silently done nothing.
#
# So every check in this repo reads the actual contents — the text in the file,
# the value the setting reports, the answer `rpm -q` gives. Never a date.
# ==============================================================================

set -euo pipefail

# ------------------------------------------------------------------------------
# say "..."  — a heading in the build log
# ------------------------------------------------------------------------------
# GitHub Actions build logs are thousands of lines long. These headings are how
# a person finds the part that went wrong.
say() {
    echo
    echo "=== $* ==="
}

# ------------------------------------------------------------------------------
# The check counter
# ------------------------------------------------------------------------------
# ok "..."   record that something is as it should be
# bad "..."  record that it is not, and remember to fail at the end
#
# Why not just exit on the first problem: because then you fix one thing, wait
# fifteen minutes for another build, and find the next one. Collecting them
# means one build tells you everything that is wrong.
AQ_FAILS=0
ok() { echo "  OK   $*"; }
bad() {
    echo "  FAIL $*" >&2
    AQ_FAILS=$((AQ_FAILS + 1))
}

# ------------------------------------------------------------------------------
# aq_finish "<what this step was>"
# ------------------------------------------------------------------------------
# Call this at the end of a script. If anything called bad(), the build stops
# here with a message GitHub shows in red at the top of the run.
aq_finish() {
    if [ "${AQ_FAILS}" -ne 0 ]; then
        echo "::error::${1}: ${AQ_FAILS} check(s) failed. Scroll up for the FAIL lines."
        exit 1
    fi
    say "${1}: all checks passed."
}

# ------------------------------------------------------------------------------
# aq_on_arm  — is this the Mac image?  (2026-12-23)
# ------------------------------------------------------------------------------
# AquariusOS is built for two kinds of processor:
#
#   x86_64   every Intel and AMD computer: the desktop, NVIDIA and handheld images
#   aarch64  Apple's own chips: the Mac image, from Containerfile.mac
#
# Most build steps are the same on both. The few that are not ask this. It goes
# by the processor and not by a setting, because the build machine IS the kind
# of processor it builds for, so it cannot be set wrong.
#
# Guide: docs/restart/mac.md.
aq_on_arm() { [ "$(uname -m)" = "aarch64" ]; }

# aq_apps_for_this_processor  — keep the AppImages this processor can run
#
# Our own apps can publish two in one release: one for Intel and AMD, one for
# Apple's chips. Reads a list of file names (or of SHA256SUMS lines) and passes on
# the ones that fit. The ones for Apple's chips end in -aarch64 or -arm64.
# ⚠️ /usr/libexec/aquarius-appimage-install has the same rule, because this file
#    is not in the finished image. Change both together.
aq_apps_for_this_processor() {
    if aq_on_arm; then
        grep -E -- '-(aarch64|arm64)\.AppImage[[:space:]]*$'
    else
        grep -vE -- '-(aarch64|arm64)\.AppImage[[:space:]]*$'
    fi
}

# ------------------------------------------------------------------------------
# aq_kernel_package / aq_kernel_version  — the kernel in this image
# ------------------------------------------------------------------------------
# The package that owns the kernel has a different name on a Mac. Fedora's is
# `kernel-core`; the one that knows Apple's hardware is `kernel-aurora-core`.
# aq_kernel_version prints the name of its folder under /usr/lib/modules.
aq_kernel_package() {
    if aq_on_arm; then echo kernel-aurora-core; else echo kernel-core; fi
}
aq_kernel_version() {
    rpm -q --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}' "$(aq_kernel_package)"
}

# ------------------------------------------------------------------------------
# aq_have <command>  — is this program in the image?
# ------------------------------------------------------------------------------
aq_have() { command -v "$1" > /dev/null 2>&1; }

# ------------------------------------------------------------------------------
# aq_installed <package> [<package>...]  — are these packages really installed?
# ------------------------------------------------------------------------------
# `dnf install` can succeed having installed something slightly different from
# what you asked for (a package that "provides" the name you typed). This asks
# the package database directly, which is the answer that matters.
aq_installed() {
    local pkg
    for pkg in "$@"; do
        if rpm -q "${pkg}" > /dev/null 2>&1; then
            ok "${pkg} $(rpm -q --queryformat '%{VERSION}-%{RELEASE}' "${pkg}")"
        else
            bad "${pkg} is NOT installed"
        fi
    done
}

# ------------------------------------------------------------------------------
# aq_file_has <file> <pattern> "<description>"
# ------------------------------------------------------------------------------
# Reads a file and checks its contents match. Contents, not clocks.
aq_file_has() {
    if [ ! -r "$1" ]; then
        bad "$3 — ${1} does not exist"
        return
    fi
    if grep -Eq "$2" "$1"; then
        ok "$3"
    else
        bad "$3 — /$2/ not found in $1"
    fi
}

# ------------------------------------------------------------------------------
# aq_output_has <pattern> <command> [arguments...]
# ------------------------------------------------------------------------------
# "Does this command's output mention this?"
#
# ⚠️ THE REASON THIS EXISTS IS A TRAP THAT COST US THE FIRST BUILD OF THE
# RESTART (2026-09-03), AND IT LOOKS LIKE NOTHING.
#
# The obvious way to write this is:
#
#     if fc-list | grep -qi "Inter"; then
#
# and it is wrong in a script that uses `set -o pipefail`, which every script in
# this folder does. Here is what actually happens:
#
#   1. grep finds the match and exits IMMEDIATELY, because that is what -q means.
#   2. fc-list is still writing, discovers nobody is reading, and is killed by
#      the operating system with a "broken pipe" signal.
#   3. `pipefail` says "report the whole pipeline as failed if ANY part of it
#      failed" — and fc-list did fail, in step 2.
#   4. So the `if` takes the ELSE branch. Finding the thing you were looking for
#      makes the check report that it is missing.
#
# On the first restart build this reported that Inter, JetBrains Mono and Sora
# were all missing from an image that contained all three.
#
# This helper runs the command to completion, keeps its output, and then greps
# that. No pipe, no signal, no lie.
aq_output_has() { # aq_output_has <pattern> <command> [args...]
    local pattern="$1"
    shift
    local tmp
    tmp="$(mktemp)"
    "$@" > "${tmp}" 2> /dev/null || true
    if grep -qi -- "${pattern}" "${tmp}"; then
        rm -f "${tmp}"
        return 0
    fi
    rm -f "${tmp}"
    return 1
}

# ------------------------------------------------------------------------------
# aq_unit_is_on_from_usr <unit> "<what it does>"
# ------------------------------------------------------------------------------
# "Is this service switched on, in a way an update cannot lose?"
#
# ⚠️ WHY THIS IS NOT `systemctl enable`, AND WHY IT MATTERS ON THIS KIND OF
# OPERATING SYSTEM. Read this before changing how any AquariusOS unit is
# switched on.
#
# `systemctl enable foo.service` writes a symlink into /etc:
#
#     /etc/systemd/system/graphical.target.wants/foo.service
#
# On an ordinary Linux machine that is exactly right. On AquariusOS it is a
# trap, because /etc is not ours. Every update takes the /etc from the new image
# and MERGES the current machine's /etc onto it: anything the person changed
# locally wins, forever. That includes DELETIONS. So:
#
#   * somebody runs `sudo systemctl disable aquarius-gdm-display` once, in 2026,
#     to try something;
#   * that deletes the /etc symlink, which the merge records as "this machine
#     does not want that file";
#   * every update from then on carefully preserves the absence. The service is
#     off on that one machine, forever, and no image can switch it back on. It
#     looks exactly like a bug in the image.
#
# Royce hit this on the bench. So AquariusOS switches its own services on the
# other way: the symlink is SHIPPED IN THE IMAGE, under /usr, which is replaced
# whole at every update and which nothing local can edit:
#
#     /usr/lib/systemd/system/graphical.target.wants/foo.service
#
# systemd reads .wants folders from every unit directory, /usr included, so this
# starts the service exactly the same way. The difference is that an update
# always restores it and no local change can silently lose it.
#
# THE HONEST COST, which belongs in the docs of anything switched on this way:
# `systemctl disable` no longer turns it off, because there is nothing in /etc
# to remove. `sudo systemctl mask <unit>` does — that writes to /etc and beats
# everything — and each of our units has its own plain-English off switch
# (`aq login scale off`, and so on) which is the one to reach for first.
#
# This helper checks the shipped link CONTENTS, in the finished image. It also
# prints what `systemctl is-enabled` thinks, as information — that command's
# answer for a /usr-shipped link differs between systemd versions, so it is
# never what a build passes or fails on.
aq_unit_is_on_from_usr() {
    local unit="$1" what="${2:-}"
    local link="/usr/lib/systemd/system/graphical.target.wants/${unit}"

    if [ ! -L "${link}" ]; then
        bad "${link} is missing — ${unit} would be installed but never start"
        return
    fi
    echo "  ${link} -> $(readlink "${link}")"
    if [ -e "${link}" ]; then
        ok "${unit} is switched on from /usr, so an update always restores it${what:+ (${what})}"
    else
        bad "the 'switched on' link for ${unit} is dangling — it points at nothing"
    fi

    # ⚠️ NOTHING OF OURS MAY BE SWITCHED ON THROUGH /etc. If a `systemctl enable`
    # ever creeps back into a build script, this is what catches it — a machine
    # would then have the same unit wanted from two places and a `disable` that
    # half-works.
    if [ -e "/etc/systemd/system/graphical.target.wants/${unit}" ]; then
        bad "${unit} is ALSO switched on through /etc — a build step ran 'systemctl enable'. See the note in aq-lib.sh."
    else
        ok "nothing switches ${unit} on through /etc (an update could lose that)"
    fi

    if aq_have systemctl; then
        echo "  (for information) systemctl is-enabled ${unit}: $(systemctl is-enabled "${unit}" 2> /dev/null || echo "no answer")"
    fi
}

# ------------------------------------------------------------------------------
# aq_dnf <arguments...>  — install things
# ------------------------------------------------------------------------------
# On Fedora 44 the `dnf` command IS dnf5, but some images also ship it under the
# name `dnf5`. This picks whichever exists so the scripts do not care.
# The `|| echo dnf` at the end is not laziness: with `set -e`, an assignment
# whose command substitution exits non-zero kills the script on the spot, and
# `command -v` exits non-zero when it finds nothing. Falling back to the plain
# name means a machine without either one fails later, at the point of use,
# with a message about dnf — rather than here, silently, with no output at all.
AQ_DNF="$(command -v dnf5 2> /dev/null || command -v dnf 2> /dev/null || echo dnf)"
aq_dnf() {
    "${AQ_DNF}" -y "$@"
}

# ------------------------------------------------------------------------------
# The login screen offers ONE desktop: GNOME  (2026-10-19)
# ------------------------------------------------------------------------------
# Royce, 2026-10-19: "Remove the first login screen where you can choose the
# desktop version and just go full GNOME. That way on startup we go straight
# into GNOME login." KDE Plasma left the image that day (decision record:
# ../docs/decision-2026-10-19-gnome-only-and-open-drives.md).
#
# GDM puts a small session button (a gear) under the password box ONLY when it
# has more than one session to offer. With Plasma gone, what is left besides
# GNOME is Game Mode's own session — gamescope-session-steam, "Steam Big
# Picture" — and, on the handheld, one more that a dependency brings along.
# Those still have to EXIST, because Game Mode's switch logs straight into
# gamescope-session-steam by name. They just must not be a CHOICE.
#
# The desktop-entry key `NoDisplay=true` does exactly that, and the reason it
# is safe is in GDM's own source (checked 2026-10-19, GNOME/gdm main):
#
#   libgdm/gdm-sessions.c  key_file_is_relevant() — the list the login screen
#                          shows — skips a session with NoDisplay OR Hidden.
#   daemon/gdm-session.c   get_session_command_for_file() — what actually
#                          STARTS a session, for the timed and automatic logins
#                          Game Mode uses — refuses only Hidden. NoDisplay is
#                          not looked at.
#
# So NoDisplay=true takes a session off the menu and leaves it startable.
# (Hidden=true would do neither job: it would stop Game Mode starting at all.)
#
# aq_hide_extra_login_sessions        edits every session file except GNOME's.
# aq_check_login_offers_only_gnome    reads them all back.

# The session files that ARE GNOME. Fedora has shipped it under both names.
AQ_GNOME_SESSIONS="gnome.desktop gnome-wayland.desktop"

aq_is_gnome_session() {
    local name
    name="$(basename "$1")"
    case " ${AQ_GNOME_SESSIONS} " in
        *" ${name} "*) return 0 ;;
    esac
    return 1
}

aq_hide_extra_login_sessions() {
    local f
    for f in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
        [ -f "${f}" ] || continue
        aq_is_gnome_session "${f}" && continue
        if grep -q '^NoDisplay=' "${f}"; then
            sed -i 's/^NoDisplay=.*/NoDisplay=true/' "${f}"
        else
            sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' "${f}"
        fi
        echo "  kept, but taken off the login screen's menu: ${f}"
    done
}

aq_check_login_offers_only_gnome() {
    local f visible=0 gnome=0
    for f in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
        [ -f "${f}" ] || continue
        if aq_is_gnome_session "${f}"; then
            gnome=1
            visible=$((visible + 1))
            if grep -q '^NoDisplay=true' "${f}" || grep -q '^Hidden=true' "${f}"; then
                bad "${f} is hidden — the login screen would have NO desktop to offer"
            fi
            continue
        fi
        if grep -q '^Hidden=true' "${f}"; then
            bad "${f} has Hidden=true — GDM would refuse to START it, not just hide it. Use NoDisplay=true."
        elif grep -q '^NoDisplay=true' "${f}"; then
            ok "$(basename "${f}") is startable but not on the login screen's menu"
        else
            bad "$(basename "${f}") is offered at the login screen — the session button (and a choice) would come back"
            visible=$((visible + 1))
        fi
    done
    if [ "${gnome}" -eq 1 ]; then
        ok "the login screen offers GNOME"
    else
        bad "no GNOME session file — the login screen would have nothing to log into"
    fi
    # gnome.desktop and gnome-wayland.desktop, if both exist, carry the same
    # name and GDM folds them into one entry, so two of those still mean one.
    if [ -e /usr/share/wayland-sessions/plasma.desktop ] || [ -e /usr/share/xsessions/plasmax11.desktop ]; then
        bad "a KDE Plasma session file is in the image — Plasma left on 2026-10-19"
    else
        ok "no KDE Plasma session anywhere"
    fi
    echo "  session files GDM will list: ${visible}, all of them GNOME"
}

# ------------------------------------------------------------------------------
# aq_check_extensions_fit_this_gnome
# ------------------------------------------------------------------------------
# "Does every GNOME add-on in the image say it works with THIS GNOME?"
#
# A GNOME Shell extension (an add-on: the dock, the tray icons, Caffeine,
# GSConnect, xremap's window-watcher, our own Aquarius Keys toggle, the
# handheld's dock) carries a small identity card called metadata.json. One line
# on that card, "shell-version", lists the GNOME versions the add-on promises to
# work with — for example ["49", "50"].
#
# GNOME refuses to start any add-on whose card does not list the GNOME that is
# running. It does this SILENTLY: no error box, no log line most people would
# ever find. The add-on is just not there. On a GNOME upgrade (Fedora 44 →
# Fedora 45 moves GNOME 50 → 51) that is exactly how a dock, or Mac-style
# shortcuts, quietly disappear.
#
# So this reads EVERY add-on folder under /usr/share/gnome-shell/extensions,
# whichever build step put it there, and fails the build for any card that does
# not list this image's GNOME. It reads the cards themselves, not a list we
# keep by hand, so an add-on added next year is checked without anyone
# remembering to add it here.
#
# Called twice: by step 40 right after GNOME's own add-ons are installed (so a
# problem shows up early), and by step 90 at the very end, once every step has
# added its own (xremap's in step 75, ours in steps 50, 75 and 78).
#
# ⚠️ The fix for a failure here is NEVER to switch GNOME's version check off
# (the "disable-extension-version-validation" setting). That would hide every
# future break of this kind too. Get a version of the add-on that lists this
# GNOME, or — for an add-on we have checked line by line — add the number to
# its card with a comment saying why.
aq_check_extensions_fit_this_gnome() {
    local shell_major meta uuid count=0
    if ! aq_have gnome-shell; then
        bad "gnome-shell is not in this image, so the add-ons could not be checked against it"
        return
    fi
    # Written to a file first and read back, rather than piped, for the reason
    # explained at aq_output_has above.
    gnome-shell --version > /tmp/aq-ext-shell-version.txt
    # The output looks like "GNOME Shell 50.3"; the add-on cards list only the
    # first number ("50").
    shell_major="$(awk '{print $3}' /tmp/aq-ext-shell-version.txt | cut -d. -f1)"
    rm -f /tmp/aq-ext-shell-version.txt
    if [ -z "${shell_major}" ]; then
        bad "could not read GNOME Shell's version number"
        return
    fi
    echo "  this image runs GNOME Shell ${shell_major}"
    for meta in /usr/share/gnome-shell/extensions/*/metadata.json; do
        [ -e "${meta}" ] || continue
        uuid="$(basename "$(dirname "${meta}")")"
        count=$((count + 1))
        if python3 - "${meta}" "${shell_major}" << 'PY'; then
import json, sys
meta = json.load(open(sys.argv[1]))
versions = [str(v) for v in meta.get("shell-version", [])]
print(f"       {meta.get('name', '?')} (version {meta.get('version', '?')}) lists GNOME Shell {', '.join(versions) or 'nothing'}")
sys.exit(0 if sys.argv[2] in versions else 1)
PY
            ok "${uuid} works with GNOME Shell ${shell_major}"
        else
            bad "${uuid} does not list GNOME Shell ${shell_major} in ${meta} — GNOME would silently refuse to start it"
        fi
    done
    if [ "${count}" -eq 0 ]; then
        bad "no GNOME add-ons found under /usr/share/gnome-shell/extensions at all"
    else
        echo "  add-ons checked: ${count}"
    fi
}

# ------------------------------------------------------------------------------
# Where repository files and their signing keys live
# ------------------------------------------------------------------------------
# A "repository file" (a .repo file) tells dnf where to download software from.
# Until Fedora 44 they all lived in /etc/yum.repos.d, and the signing keys that
# go with them in /etc/pki/rpm-gpg.
#
# Fedora 45 moved the ones that come inside packages to /usr/share/dnf5/repos.d
# and their keys to /usr/share/pki/rpm-gpg (seen 2026-11-25: Fedora's own repos,
# RPM Fusion's and Terra's all land there now). A person's own changes go in
# /etc/dnf/repos.override.d. The old folders still work, and some packages still
# use them.
#
# So every check that looks for a repository file has to look in ALL of these,
# or it can report "nothing here" while the file sits in the folder next door.
# Folders that do not exist are simply skipped by the checks.
AQ_REPO_DIRS="/etc/yum.repos.d /usr/share/dnf5/repos.d /etc/dnf/repos.override.d"
AQ_KEY_DIRS="/etc/pki/rpm-gpg /usr/share/pki/rpm-gpg"
export AQ_REPO_DIRS AQ_KEY_DIRS
