#!/usr/bin/bash
# ==============================================================================
# Mac step — Steam, and what games need
# ==============================================================================
# Runs ONLY in the Mac image (Containerfile.mac). The PC images do this in step
# 68-gaming.sh, with Steam and 32-bit libraries made for Intel and AMD.
#
# STEAM ON A MAC is Valve's own Steam for ARM computers, started by a small
# package from Aurora Silicon. NOTHING FROM VALVE IS IN THAT PACKAGE. The first
# time a person opens Steam, it downloads Valve's client into their home folder.
#
# HOW A GAME MADE FOR A PC RUNS:
#
#   fex-emu         translates Intel and AMD programs for Apple's chip
#   aurora-proton   runs Windows games. The large part (about 620 MB) is
#                   downloaded when a person first opens Steam
#   fex-emu-rootfs-fedora, mesa-aurora-fex-guest
#                   the Intel/AMD libraries and graphics driver that Linux games
#                   expect. About 2 GB, and without them those games don't start
#
# WHAT PEOPLE SEE HAS OUR NAME (Royce, 2026-12-27): Aurora's window with your
# games is "Miracle Games", and its Windows tool is "Miracle Proton" in Steam. The
# insides stay Aurora's, because that is where the work for Apple's chips is.
#
# GAMESCOPE is Fedora's own package. It is right for a game in a window. Game
# Mode uses a changed one, see step 71-game-mode.sh.
#
# Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

if ! aq_on_arm; then
    echo "AQUARIUS ERROR: this step is only for the Mac image." >&2
    exit 1
fi

AQ_GAMING=(
    gamescope gamemode aurora-gamemode mangohud steam-devices
    steam aurora-steam-native aurora-proton
    fex-emu fex-emu-thunks fex-emu-rootfs-fedora mesa-aurora-fex-guest
)
# Aurora's own identity and the other power switch (the list in step 11), and
# Aurora's ffmpeg, which would push out the full one from step 20.
AQ_KEEP_OUT=(
    aurora-platform aurora-release aurora-logos aurora-firstboot
    aurora-gnome-topbar power-profiles-daemon
    ffmpeg-free 'libav*-free' 'libsw*-free' libavcodec-freeworld
)

say "Steam, Gamescope and the translation layer"
aq_dnf install --exclude="$(IFS=,; echo "${AQ_KEEP_OUT[*]}")" "${AQ_GAMING[@]}"
aq_installed "${AQ_GAMING[@]}"

# The driver for translated games is laid over this folder at every start. The
# package only says that the folder will exist, and on the finished Mac nobody
# can make a folder in /usr.
say "The Intel/AMD graphics driver for translated games"
install -d -m 0755 /usr/share/guestos/fex-mesa
AQ_ROOTFS=/usr/share/fex-emu/RootFS/default.erofs
if [ -s "${AQ_ROOTFS}" ]; then ok "the Intel/AMD libraries are here ($(du -Lh "${AQ_ROOTFS}" | cut -f1))"; else bad "${AQ_ROOTFS} is missing"; fi
if [ "$(systemctl is-enabled aurora-fex-mesa.service 2> /dev/null)" = "enabled" ]; then
    ok "it is set up at every start"
else
    bad "aurora-fex-mesa.service is not switched on"
fi

say "Steam starts the ARM way"
aq_file_has /usr/bin/steam 'steam-native4k' "the steam command is Aurora's"
if [ "$(rpm -q --queryformat '%{ARCH}' steam)" = "aarch64" ]; then ok "and made for this processor"; else bad "steam is not an ARM package"; fi

# A deleted game would keep its room for as long as a snapshot remembers it. This
# has to happen while nothing of Steam runs, so it goes into Aurora's launcher,
# where Steam's folder is known and before anything starts. Steam starts either way.
say "Games stay out of the hourly snapshots"
sed -i '/^# Games run under GameMode/i\
# MiracleOS: installed games stay out of the hourly snapshots.\
/usr/libexec/aquarius-mac-games-apart ${aurora_proton_lease:+--lease "$aurora_proton_lease"} "${AURORA_STEAM_ROOT:-$HOME/.steam/root}" || :\
' /usr/bin/steam
bash -n /usr/bin/steam
aq_file_has /usr/bin/steam '^/usr/libexec/aquarius-mac-games-apart ' "it looks before each start of Steam"

say "Our name on Aurora's game tools"
python3 -I /ctx/build_files/mac-games-name.py /usr/libexec/aurora-steam-native /usr/share/aurora-proton/current
rm /usr/share/applications/org.aurorasilicon.Play.desktop /usr/share/icons/hicolor/scalable/apps/org.aurorasilicon.Play.svg
bash -n /usr/libexec/aurora-steam-native/prepare-proton
desktop-file-validate /usr/share/applications/org.miracleos.Games.desktop
ok "Miracle Games and Miracle Proton"

aq_finish "Steam on a Mac"
