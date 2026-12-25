#!/usr/bin/bash
# ==============================================================================
# STEP 7 — Identity: teaching the OS to call itself AquariusOS
# ==============================================================================
# WHAT THIS IS FOR
#
# Every Linux system keeps a small text file that says what it is called. It
# lives at /usr/lib/os-release, and /etc/os-release is a shortcut pointing at
# it. Almost everything that displays the name of the operating system reads
# that one file: the boot menu, the login screen, `neofetch`, installers,
# support tools, bug reporters.
#
# Because we build on top of Fedora, that file arrives saying "Fedora Linux".
# This script rewrites the handful of lines a human actually reads.
#
# IS THIS SAFE? Yes — because we do it HERE, at build time, inside the image.
# The "never edit os-release" advice you may have read applies to editing a
# running, booted system. Editing the recipe is how every Fedora derivative in
# existence is made, Bazzite included.
#
# ------------------------------------------------------------------------------
# ⚠️ ID STAYS `fedora`, AND THAT IS DELIBERATE
# ------------------------------------------------------------------------------
# os-release has two kinds of field. NAME and PRETTY_NAME are for people.
# ID and VERSION_ID are for programs — and a great many programs use them to
# build a URL: which repository to add, which package to download, which driver
# to install. RPM Fusion's own instructions, NVIDIA's, and every "install this
# on Fedora" script on the internet read ID.
#
# AquariusOS *is* Fedora underneath, exactly and completely. Changing ID to
# something else would break every one of those and gain nothing.
#
# (On the old Bazzite line this line said `ID=bazzite`, because that is what we
# inherited and changing it would have broken Bazzite's own scripts. Same
# reasoning, different answer, because the base changed.)
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

IMAGE_PRETTY_NAME="AquariusOS"
IMAGE_HOSTNAME="aquarius"
IMAGE_VARIANT_ID="aquarius-os"
LOGO_ICON="aquarius-logo"
# The Aquarius blue, written the way a terminal wants it. This is what colours
# the logo in `neofetch` and friends.
#
# It is `aquariusBlue` at its ICE value, #2C8FC4 — the accent of the palette
# AquariusOS boots into — written as the red, green and blue numbers a terminal
# understands: 44, 143, 196. The `0;38;2;` in front is "plain text, and here
# comes a 24-bit colour", which is the exact shape Bazzite used and the shape
# every tool that reads this field expects.
#
# (Until 2026-09-06 this was 0;38;2;138;180;255 — the retired Starlight blue
# #8AB4FF. That palette is gone; see branding/tokens.md.)
LOGO_COLOR="0;38;2;44;143;196"

IMAGE_NAME="${IMAGE_NAME:-aquarius-os}"
IMAGE_VENDOR="${IMAGE_VENDOR:-stoneharborent}"
NVIDIA="${NVIDIA:-0}"
HANDHELD="${HANDHELD:-0}"

# Which edition this is, in words, for the About page.
#
# Three answers, because there are three images. The handheld one is checked
# FIRST: it is an AMD image (NVIDIA=0) and would otherwise call itself the
# Desktop Edition, which is the one thing it certainly is not. See
# build_files/78-handheld.sh.
if aq_on_arm; then
    IMAGE_VARIANT="Mac Edition"
elif [ "${HANDHELD}" = "1" ]; then
    IMAGE_VARIANT="Handheld Edition"
elif [ "${NVIDIA}" = "1" ]; then
    IMAGE_VARIANT="NVIDIA Edition"
else
    IMAGE_VARIANT="Desktop Edition"
fi

HOME_URL="https://github.com/${IMAGE_VENDOR}/aquarius-os"
BUG_REPORT_URL="https://github.com/${IMAGE_VENDOR}/aquarius-os/issues"

FEDORA_VERSION="$(rpm -E %fedora)"
BUILD_DATE="$(date -u +%Y%m%d)"
KERNEL_VERSION="$(aq_kernel_version)"

say "Giving this image its name: ${IMAGE_PRETTY_NAME} — ${IMAGE_VARIANT}"

# ------------------------------------------------------------------------------
# A machine-readable note about this image
# ------------------------------------------------------------------------------
# Not part of any standard — it is ours, and it is what our own tools (and a
# person running `cat` on it) read to answer "what exactly am I running?".
# `bootc upgrade` uses the image reference to know where updates come from.
IMAGE_INFO="/usr/share/aquarius/image-info.json"
IMAGE_REF="ostree-unverified-registry:ghcr.io/${IMAGE_VENDOR}/${IMAGE_NAME}"

install -d -m 0755 "$(dirname "${IMAGE_INFO}")"
cat > "${IMAGE_INFO}" << EOF
{
  "image-name": "${IMAGE_NAME}",
  "image-vendor": "${IMAGE_VENDOR}",
  "image-ref": "${IMAGE_REF}",
  "image-tag": "latest",
  "base-image-name": "quay.io/fedora/fedora-bootc:${FEDORA_VERSION}",
  "desktop": "gnome",
  "nvidia": ${NVIDIA},
  "handheld": ${HANDHELD},
  "fedora-version": "${FEDORA_VERSION}",
  "kernel-version": "${KERNEL_VERSION}",
  "version": "${FEDORA_VERSION}.${BUILD_DATE}",
  "version-pretty": "${IMAGE_PRETTY_NAME} ${FEDORA_VERSION} (${BUILD_DATE})"
}
EOF
echo "${IMAGE_INFO} is now:"
cat "${IMAGE_INFO}"
python3 -c "import json; json.load(open('${IMAGE_INFO}'))" \
    && ok "image-info.json is valid JSON"

# ------------------------------------------------------------------------------
# os-release
# ------------------------------------------------------------------------------
OS_RELEASE="/usr/lib/os-release"

set_field() {
    local field="$1" value="$2"
    if grep -q "^${field}=" "${OS_RELEASE}"; then
        sed -i "s|^${field}=.*|${field}=${value}|" "${OS_RELEASE}"
    else
        echo "${field}=${value}" >> "${OS_RELEASE}"
    fi
}

set_field NAME "\"${IMAGE_PRETTY_NAME}\""
set_field PRETTY_NAME "\"${IMAGE_PRETTY_NAME}\""
set_field VARIANT "\"${IMAGE_VARIANT}\""
set_field VARIANT_ID "${IMAGE_VARIANT_ID}"
set_field DEFAULT_HOSTNAME "\"${IMAGE_HOSTNAME}\""
set_field LOGO "${LOGO_ICON}"
set_field ANSI_COLOR "\"${LOGO_COLOR}\""
set_field HOME_URL "\"${HOME_URL}\""
set_field BUG_REPORT_URL "\"${BUG_REPORT_URL}\""
set_field DOCUMENTATION_URL "\"${HOME_URL}\""
set_field SUPPORT_URL "\"${HOME_URL}\""

# /etc/os-release must stay a link to the real file. If the two ever become
# separate copies they drift, and half the system reads the stale one.
ETC_OS_RELEASE="/etc/os-release"
if [ -L "${ETC_OS_RELEASE}" ] && [ "$(readlink -f "${ETC_OS_RELEASE}")" = "${OS_RELEASE}" ]; then
    ok "${ETC_OS_RELEASE} is the standard link to ${OS_RELEASE}"
else
    echo "NOTE: ${ETC_OS_RELEASE} was not the standard link. Restoring it."
    ln -snf ../usr/lib/os-release "${ETC_OS_RELEASE}"
fi

# ------------------------------------------------------------------------------
# The hostname
# ------------------------------------------------------------------------------
# DEFAULT_HOSTNAME above is what systemd falls back to when nothing else says
# otherwise. Writing /etc/hostname as well would override anything the person
# chose during installation, which is not ours to do — so we do not.
say "Hostname"
echo "  DEFAULT_HOSTNAME is '${IMAGE_HOSTNAME}' — a machine with no name of its"
echo "  own comes up as 'aquarius'. Anything set at install time still wins."
#
# ⚠️ DO NOT ADD A CHECK HERE FOR /etc/hostname BEING ABSENT. There was one, and
# it failed the second CI run of the restart (2026-09-03) on an image that was
# perfectly correct.
#
# The reason is that /etc/hostname is not ours during a build. The container
# tooling writes the BUILD CONTAINER's own name into it for the duration of each
# step — the failing run found "d40c5518d241" in there, which is a container id,
# not anything this repository put on disk — and removes it again when the step
# is committed. So the file is visible from inside the build, is not in the
# finished image, and cannot be usefully inspected from either side.
#
# What actually decides the hostname is DEFAULT_HOSTNAME in os-release, which is
# checked below with everything else.
echo "  (What /etc/hostname says during a build is the build container's own"
echo "   name and means nothing. It is not committed into the image.)"

# ------------------------------------------------------------------------------
# Which filesystem a fresh install should use
# ------------------------------------------------------------------------------
# ⚠️ WITHOUT THIS, YOU CANNOT BUILD AN INSTALLER AT ALL. The very first attempt
# at an ISO (2026-09-03) got all the way to the builder and stopped with:
#
#     error: cannot build manifest: no default root filesystem type specified
#     in container, please use "--rootfs" to set manually
#
# The reason is a real difference between where we came from and where we are.
# Bazzite was a finished desktop distribution and had already answered this
# question. Fedora's bare bootable image has not — it is a base for other people
# to build on, and "which filesystem should a machine be installed with" is one
# of the things it deliberately leaves to whoever builds on it. That is us.
#
# The answer is btrfs, and it is not an arbitrary pick:
#
#   * it can take instant snapshots, which pairs with an OS that already rolls
#     back the system half — snapshots cover the home half too;
#   * it compresses transparently, which on a machine holding video is real disk
#     space rather than a rounding error;
#   * it is what Fedora Workstation has installed by default since Fedora 33, so
#     it is the best-tested path on this hardware, and it is what the Bazzite
#     line was already using.
#
# Putting it in the IMAGE rather than passing --rootfs on a command line means
# every way of installing this OS gets the same answer: our ISO build, a
# `bootc install to-disk` somebody runs by hand, anything later. Files here are
# merged in alphabetical order, so the "20-" prefix leaves room for Fedora to
# ship a "00-" default and for a future variant to override with a higher one.
say "Which filesystem a fresh install should use"
install -d -m 0755 /usr/lib/bootc/install
cat > /usr/lib/bootc/install/20-aquarius.toml << 'EOF'
# AquariusOS installs onto btrfs: snapshots and transparent compression, and it
# is what Fedora Workstation has used by default since Fedora 33.
# Set here, in the image, so that every installer agrees without being told.
[install.filesystem.root]
type = "btrfs"
EOF
cat /usr/lib/bootc/install/20-aquarius.toml
aq_file_has /usr/lib/bootc/install/20-aquarius.toml \
    '^type = "btrfs"$' "a fresh install knows to use btrfs"

# ------------------------------------------------------------------------------
# Check the identity actually applied
# ------------------------------------------------------------------------------
say "Checking the AquariusOS identity"

echo "--- ${OS_RELEASE} ---"
cat "${OS_RELEASE}"
echo "---"

for f in "${OS_RELEASE}" "${ETC_OS_RELEASE}"; do
    aq_file_has "$f" '^NAME="AquariusOS"$' "${f}: NAME"
    aq_file_has "$f" '^PRETTY_NAME="AquariusOS"$' "${f}: PRETTY_NAME"
    aq_file_has "$f" "^VARIANT=\"${IMAGE_VARIANT}\"$" "${f}: VARIANT"
    aq_file_has "$f" "^VARIANT_ID=${IMAGE_VARIANT_ID}$" "${f}: VARIANT_ID"
    aq_file_has "$f" "^DEFAULT_HOSTNAME=\"${IMAGE_HOSTNAME}\"$" "${f}: DEFAULT_HOSTNAME"
    aq_file_has "$f" "^LOGO=${LOGO_ICON}$" "${f}: LOGO"
    aq_file_has "$f" '^HOME_URL="https://github\.com/' "${f}: HOME_URL is ours"
    aq_file_has "$f" '^ID=fedora$' "${f}: ID stays fedora (deliberate — see the header)"
    aq_file_has "$f" "^VERSION_ID=${FEDORA_VERSION}$" "${f}: VERSION_ID is the Fedora release"
done

# LOGO names an icon, and an icon that is not there makes the About page show a
# blank space with no error.
LOGO_FILE="/usr/share/icons/hicolor/scalable/apps/${LOGO_ICON}.svg"
if [ -s "${LOGO_FILE}" ]; then
    ok "LOGO=${LOGO_ICON} points at a file that exists"
else
    bad "LOGO is '${LOGO_ICON}' but ${LOGO_FILE} does not exist"
fi

aq_finish "AquariusOS identity"
