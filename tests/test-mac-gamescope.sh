#!/usr/bin/env bash
# Does aquarius-mac-gamescope pick the device the screen is on? Uses pretend
# devices, so it runs anywhere:   ./tests/test-mac-gamescope.sh
set -euo pipefail
cd "$(dirname "$0")/.."
D="$(mktemp -d)"
trap 'rm -rf "${D}"' EXIT
fails=0
check() { # check <what> <expected> [NAME=value...]
    local got
    got="$(env -u GAMESCOPE_PREFER_DRM AQ_DRM_DIR="${D}/drm" AQ_GAMESCOPE="${D}/fake" "${@:3}" \
        mac_files/system/usr/libexec/aquarius-mac-gamescope --steam 2> /dev/null)"
    if [ "${got}" = "$2 --backend drm --max-scale 2 --cursor-scale-height 1440 --steam" ]; then echo "  ok   $1"; else echo "  FAIL $1: ${got}"; fails=1; fi
}
# shellcheck disable=SC2016
printf '#!/bin/sh\necho "${GAMESCOPE_PREFER_DRM:-none} $*"\n' > "${D}/fake"
chmod +x "${D}/fake"

mkdir -p "${D}/drm/card0" "${D}/drm/renderD128"
check "no screen device at all" none
mkdir -p "${D}/drm/card1/" "${D}/drm/card1-HDMI-A-1"
echo disconnected > "${D}/drm/card1-HDMI-A-1/status"
check "nothing plugged in: the device that has a plug" /dev/dri/card1
mkdir -p "${D}/drm/card2-eDP-1"
echo connected > "${D}/drm/card2-eDP-1/status"
check "the device with a screen wins over an empty plug" /dev/dri/card2
check "a person's own choice wins" /dev/dri/card7 GAMESCOPE_PREFER_DRM=/dev/dri/card7
exit "${fails}"
