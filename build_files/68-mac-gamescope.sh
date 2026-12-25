#!/usr/bin/bash
# ==============================================================================
# Mac step — Gamescope
# ==============================================================================
# Runs ONLY in the Mac image (Containerfile.mac). The PC images get Gamescope in
# step 68-gaming.sh, together with Steam, which a Mac does not have yet.
#
# Gamescope gives a game its own private screen in a window: the game can think
# it is at 1280x800 while the Mac's screen stays sharp, and the picture is
# scaled up cleanly.
#
# FEDORA'S OWN PACKAGE IS ENOUGH FOR THAT. It used to stop on a Mac with
# "physical device has no primary node" (ValveSoftware/gamescope#1966). The
# graphics driver was the part to fix, and Aurora's, which step 11 installs,
# now gives the answer Gamescope asks for.
#
# ⚠️ IT IS NOT ENOUGH FOR GAME MODE, where Gamescope has the whole screen and no
# GNOME is running. On a Mac the graphics chip and the screen are two separate
# devices, and Fedora's Gamescope looks for the screen on the graphics chip.
# Aurora patches Gamescope for its SteamOS (--prefer-drm, in
# aurora-silicon/steamos-aurora, layer/patches/gamescope). Whoever brings Game
# Mode to the Mac needs that patch.
#
# Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

if ! aq_on_arm; then
    echo "AQUARIUS ERROR: this step is only for the Mac image." >&2
    exit 1
fi

say "Gamescope"
aq_dnf install gamescope
aq_installed gamescope

aq_finish "Gamescope on a Mac"
