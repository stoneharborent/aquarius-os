#!/usr/bin/bash
# ==============================================================================
# Mac step — take out what cannot work on a Mac
# ==============================================================================
# Runs ONLY in the Mac image (Containerfile.mac), near the end.
#
# The Mac image is built from the same files as the PC images, so it arrives
# with launchers, services and suggested apps that only exist for Intel and AMD
# computers. An icon that cannot open, or an app that cannot be installed, is
# worse than no icon, so everything a person could see or that would start by
# itself is taken out here. It runs AFTER the steps that check those files, so
# those checks stay exactly as strict as they are on the PC images.
#
# Helper programs nobody can see are left where they are. They start nothing,
# and `aq resolve`, `aq game`, `aq decky` and `aq handheld` say plainly that they
# are not for a Mac.
#
# When something here gets a version for Apple's chips, delete its line.
# Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

if ! aq_on_arm; then
    echo "AQUARIUS ERROR: this step is only for the Mac image." >&2
    exit 1
fi

APPS=/usr/share/applications
SYSTEM=/usr/lib/systemd/system
USER_UNITS=/usr/lib/systemd/user

say "Launchers, services and settings for things a Mac cannot run"
AQ_REMOVE=(
    # DaVinci Resolve: Blackmagic has no version for ARM Linux.
    "${APPS}/aquarius-davinci-resolve.desktop"
    "${APPS}/aquarius-install-resolve.desktop"
    "${APPS}/aquarius-remove-resolve.desktop"
    "${APPS}/aquarius-resolve-settings.desktop"
    "${APPS}/aquarius-update-resolve.desktop"
    "${SYSTEM}/aquarius-resolve-cdi.service"
    "${USER_UNITS}/aquarius-resolve-prepare.service"
    "${USER_UNITS}/aquarius-resolve-update-check.service"
    "${USER_UNITS}/aquarius-resolve-update-check.service.d"
    "${USER_UNITS}/aquarius-resolve-update-check.timer"
    "${USER_UNITS}/graphical-session.target.wants/aquarius-resolve-prepare.service"
    "${USER_UNITS}/timers.target.wants/aquarius-resolve-update-check.timer"
    /usr/share/mime/packages/aquarius-resolve.xml
    /usr/share/pipewire/pipewire.conf.d/50-aquarius-resolve-virtual-input.conf

    # Steam, Game Mode and Decky. Aurora has a Steam for Macs; that comes later.
    "${APPS}/aquarius-game-mode.desktop"
    "${APPS}/aquarius-steam-bigpicture.desktop"
    "${APPS}/aquarius-decky.desktop"
    "${USER_UNITS}/aquarius-game-tidy.service"
    "${USER_UNITS}/graphical-session.target.wants/aquarius-game-tidy.service"
    "${USER_UNITS}/gamescope-session-plus@.service.d"
    /etc/gamescope-session-plus

    # Aquarius Writer and Aquarius Editor: Intel and AMD Linux only so far.
    "${APPS}/aquarius-writer.desktop"
    /usr/bin/aquarius-writer
    /usr/bin/aquarius-editor
    /usr/share/aquarius/apps/aquarius-editor.desktop.in

    # The virtual camera's kernel part is only built for PC kernels.
    /usr/lib/modules-load.d/aquarius-v4l2loopback.conf
    /usr/lib/modprobe.d/aquarius-v4l2loopback.conf

    # The USB4 rescue is for one PC motherboard. A Mac has Thunderbolt of its own.
    "${SYSTEM}/aquarius-usb4-rescue.service"
    /usr/lib/udev/rules.d/76-aquarius-usb4.rules
)
for path in "${AQ_REMOVE[@]}"; do
    # A name that is not there means the file was renamed, and the renamed one
    # would ship. So a missing file is a failure and not a success.
    if [ -e "${path}" ] || [ -L "${path}" ]; then
        rm -rf -- "${path}"
        echo "  removed ${path}"
    else
        bad "${path} is not in the image — it was renamed or removed; update the list in this script"
    fi
done

say "Nothing left behind points at what was removed"
find "${SYSTEM}" "${USER_UNITS}" -path '*.wants/*' -name 'aquarius-*' -xtype l > /tmp/aq-dangling.txt
if [ -s /tmp/aq-dangling.txt ]; then
    bad "services are switched on that no longer exist:"
    sed 's/^/       /' /tmp/aq-dangling.txt >&2
else
    ok "every AquariusOS service that is switched on exists"
fi
if grep -lE '^Exec=.*(resolve|steam|decky|aquarius-game-mode|aquarius-writer)' "${APPS}"/*.desktop > /tmp/aq-left.txt; then
    bad "launchers for removed apps are still in the menu:"
    sed 's/^/       /' /tmp/aq-left.txt >&2
else
    ok "no launcher opens an app this image does not have"
fi
rm -f /tmp/aq-dangling.txt /tmp/aq-left.txt

# ------------------------------------------------------------------------------
# The suggested apps
# ------------------------------------------------------------------------------
# Two files list them: what the chooser shows, and what `aq apps install --all`
# fetches. Both are cut the same way.
say "Suggested apps with no version for a Mac"
AQ_NO_ARM_APPS=(
    os.aquarius.editor
    # Flathub only has these for Intel and AMD (asked 2026-12-23). Fedora's own
    # packages of OBS and Blender may be the way to bring them back.
    com.obsproject.Studio
    com.obsproject.Studio.Plugin.Gstreamer
    com.obsproject.Studio.Plugin.PipeWireAudioCapture
    org.blender.Blender
    # Recording a game's own picture, and AMD/Intel recording hardware.
    com.obsproject.Studio.Plugin.OBSVkCapture
    org.freedesktop.Platform.VulkanLayer.OBSVkCapture
    com.obsproject.Studio.Plugin.GStreamerVaapi
    # The Gaming shelf. It comes back together with Steam.
    com.heroicgameslauncher.hgl
    net.lutris.Lutris
    net.davidotek.pupgui2
    com.github.Matoking.protontricks
)
python3 - "${AQ_NO_ARM_APPS[@]}" << 'PY'
import pathlib
import re
import sys

unwanted = set(sys.argv[1:])
gone = set()
for path in (pathlib.Path("/usr/share/aquarius/apps/catalog.ini"),
             *pathlib.Path("/usr/share/flatpak/preinstall.d").glob("aquarius-*.preinstall")):
    kept, skipping = [], False
    for line in path.read_text(encoding="utf-8").splitlines(keepends=True):
        heading = re.match(r"\[(?:Flatpak Preinstall )?([^\]]+)\]", line)
        if heading:
            skipping = heading.group(1) in unwanted
            if skipping:
                gone.add(heading.group(1))
        # Comments and blank lines belong to nobody, so they stay.
        if not skipping or line.startswith("#") or not line.strip():
            kept.append(line)
    path.write_text("".join(kept), encoding="utf-8")
for name in sorted(gone):
    print("  no longer suggested:", name)
if unwanted - gone:
    sys.exit("not on either list, so check the spelling: " + ", ".join(sorted(unwanted - gone)))
PY
if /usr/libexec/aquarius-creator-apps-install --help > /dev/null 2>&1; then
    ok "the app installer still starts"
else
    echo "  (for information) the app installer has no --help to try"
fi

# Ask Flathub about every app that is left. Same rule as step 64: a clear "no"
# fails the build, and a Flathub that cannot be reached does not.
say "Every app still suggested has a version for this Mac"
AQ_LIST="$(sed -n 's/^\[Flatpak Preinstall \([^]]*\)\].*/\1/p' /usr/share/flatpak/preinstall.d/aquarius-*.preinstall | sort -u)"
for id in ${AQ_LIST}; do
    answer="$(curl -fsS --max-time 30 --retry 2 --retry-delay 3 "https://flathub.org/api/v2/summary/${id}" 2> /dev/null || true)"
    arches="$(printf '%s' "${answer}" | python3 -c 'import json,sys; print(" ".join(json.load(sys.stdin).get("arches") or []))' 2> /dev/null || true)"
    case " ${arches} " in
        *" aarch64 "*) ok "${id}" ;;
        "  ") echo "  ??   Flathub did not say which computers ${id} is for" ;;
        *) bad "${id} is only for: ${arches}. Add it to AQ_NO_ARM_APPS in this script." ;;
    esac
done

# ------------------------------------------------------------------------------
# The dock
# ------------------------------------------------------------------------------
say "The Mac's dock"
glib-compile-schemas --strict /usr/share/glib-2.0/schemas
AQ_DOCK="$(GSETTINGS_BACKEND=memory gsettings get org.gnome.shell favorite-apps)"
echo "  ${AQ_DOCK}"
AQ_DOCK_COUNT=0
for app in $(printf '%s' "${AQ_DOCK}" | tr -d "[]',"); do
    AQ_DOCK_COUNT=$((AQ_DOCK_COUNT + 1))
    if [ -r "${APPS}/${app}" ]; then ok "dock: ${app}"; else bad "dock: ${app} is not installed"; fi
done
if [ "${AQ_DOCK_COUNT}" -lt 5 ]; then bad "only ${AQ_DOCK_COUNT} apps on the dock"; fi

update-desktop-database "${APPS}"
update-mime-database /usr/share/mime

aq_finish "Taking out what a Mac cannot run"
