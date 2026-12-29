#!/usr/bin/env bash
# ==============================================================================
# The Mac recipe has not fallen behind the PC one
# ==============================================================================
# Containerfile and Containerfile.mac are two files that run mostly the same
# scripts. The easy mistake is adding a step to one and forgetting the other:
# everything still builds, and the Mac is simply missing a feature. This needs
# no image and takes a second.
#
#     ./tests/check-mac-recipe.sh
# ==============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."

# Steps a Mac does without, and why.
NOT_ON_A_MAC="
58-kernel-pin.sh             PC kernel; a Mac has 11-mac-hardware.sh
60-nvidia.sh                 PC driver; a Mac has 60-mac-nvidia.sh
62-resolve-runtime.sh        no DaVinci Resolve for ARM Linux
63-resolve-runtime-bake.sh   no DaVinci Resolve for ARM Linux
stage-resolve-menu.sh        no DaVinci Resolve for ARM Linux
62-virtual-camera.sh         kernel part is only made for PC kernels
68-gaming.sh                 Steam for Intel and AMD; a Mac has 68-mac-gaming.sh
78-handheld.sh               one PC handheld
78-handheld-audio-build.sh   one PC handheld
79-usb4-rescue.sh            one PC motherboard
81-decky.sh                  its program is for Intel and AMD
"
ONLY_ON_A_MAC="11-mac-hardware.sh 12-mac-nvidia-build.sh 21-mac-plymouth-build.sh 21-mac-plymouth.sh 60-mac-nvidia.sh 68-mac-gaming.sh 73-mac-dictate-build.sh 83-miracle-drive.sh 87-mac-dictate.sh 87-mac-prores.sh 88-mac-trim.sh 88-mac-desktop-build.sh 89-mac-desktop.sh"

steps() { grep -v '^#' "$1" | grep -oE '/ctx/build_files/[a-z0-9-]+\.sh' | sed 's|.*/||'; }
fails=0
fail() { echo "  FAIL $*"; fails=1; }

pc="$(steps Containerfile)"
mac="$(steps Containerfile.mac)"
for step in ${pc}; do
    if grep -qx "${step}" <<< "${mac}"; then
        if grep -q "^${step} " <<< "${NOT_ON_A_MAC}"; then fail "${step} runs on a Mac but is on the list of steps that do not"; fi
    elif grep -q "^${step} " <<< "${NOT_ON_A_MAC}"; then
        echo "  ok   ${step} is left out on purpose"
    else
        fail "${step} is in Containerfile but not in Containerfile.mac. Add it there, or to the list in this file with the reason."
    fi
done
for step in ${mac}; do
    if ! grep -qx "${step}" <<< "${pc}" && [[ " ${ONLY_ON_A_MAC} " != *" ${step} "* ]]; then
        fail "${step} is only in Containerfile.mac, and is not on the list of Mac-only steps"
    fi
done
for name in XREMAP_VERSION XREMAP_COMMIT; do
    if [ "$(grep "^ARG ${name}=" Containerfile)" = "$(grep "^ARG ${name}=" Containerfile.mac)" ]; then
        echo "  ok   ${name} is the same in both"
    else
        fail "${name} differs between Containerfile and Containerfile.mac"
    fi
done

if [ "${fails}" -ne 0 ]; then
    echo "::error::The Mac recipe and the PC recipe do not agree. See the FAIL lines."
    exit 1
fi
echo "The two recipes agree."
