#!/usr/bin/bash
# ==============================================================================
# Mac step — an NVIDIA card in a box beside the Mac
# ==============================================================================
# Runs in every Mac build, and does nothing unless NVIDIA=1.
#
# The PC images have 60-nvidia.sh. This is not that script, because almost
# nothing is shared: the driver comes from somewhere else, and a Mac always
# keeps its own graphics as well. So the card must be able to be absent, and
# nothing here may take over the start of the Mac.
#
# FOUR PARTS:
#
#   1. the kernel's half of the driver, compiled in 12-mac-nvidia-build.sh
#   2. the other half (Vulkan, OpenGL, CUDA, video), from NVIDIA. The two halves
#      must have exactly the same version number, or neither works.
#   3. `aurora-nvidia-egpu`, from Aurora: notices the card, starts the driver,
#      and points programs at the card only while a screen is plugged into it
#   4. checks
#
# Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

BUILT=/ctx-nvidia/out
case "${NVIDIA:-0}" in
    0)
        say "This is the ordinary Mac image — no NVIDIA driver"
        if [ -e "${BUILT}" ]; then bad "NVIDIA parts were built for an image that does not want them"; fi
        aq_finish "Leaving NVIDIA out"
        exit 0
        ;;
    1) say "This is the Mac image for an external NVIDIA card" ;;
    *)
        echo "AQUARIUS ERROR: NVIDIA is '${NVIDIA}'. It must be 0 or 1." >&2
        exit 1
        ;;
esac

# NVIDIA's download for each driver version, and its fingerprint. When Aurora
# moves to a new driver, the build stops here and prints the line to add.
# Compare it with NVIDIA's own (the same address with .sha256sum at the end).
declare -A NVIDIA_SHA256=(
    [620.85.02]=877d18c040c4a02246ef0a58df343dc606a3593adb9fc342bc49e6fd36f8bdf2
)

DRIVER="$(cat "${BUILT}/driver-version")"
KERNEL="$(aq_kernel_version)"
KDIR="/usr/lib/modules/${KERNEL}"
WORK=/var/tmp/nvidia-install
mkdir -p "${WORK}"

say "The kernel's half"
if [ "$(cat "${BUILT}/kernel-version")" != "${KERNEL}" ]; then
    echo "AQUARIUS ERROR: the driver was compiled for $(cat "${BUILT}/kernel-version")" >&2
    echo "                and this image has ${KERNEL}." >&2
    exit 1
fi
install -d -m 0755 "${KDIR}/extra/nvidia"
install -m 0644 "${BUILT}"/modules/*.ko "${KDIR}/extra/nvidia/"
install -D -m 0644 "${BUILT}/COPYING" /usr/share/licenses/nvidia-open-aurora/COPYING
depmod -a "${KERNEL}"

say "The other half, version ${DRIVER}"
FILE="NVIDIA-Linux-aarch64-${DRIVER}.run"
URL="https://us.download.nvidia.com/XFree86/aarch64/${DRIVER}/${FILE}"
curl -fsSL --retry 3 -o "${WORK}/${FILE}" "${URL}"
GOT="$(sha256sum "${WORK}/${FILE}" | cut -d' ' -f1)"
if [ "${NVIDIA_SHA256[${DRIVER}]:-}" != "${GOT}" ]; then
    echo "AQUARIUS ERROR: the fingerprint of ${FILE} is not the one in this script." >&2
    echo "                here     : ${NVIDIA_SHA256[${DRIVER}]:-this version is not in the list}" >&2
    echo "                download : ${GOT}" >&2
    echo "                NVIDIA   : $(curl -fsSL "${URL}.sha256sum" || echo 'did not say')" >&2
    exit 1
fi
ok "the download is the one we checked"
sh "${WORK}/${FILE}" --extract-only --target "${WORK}/driver" > /dev/null
(
    cd "${WORK}/driver"
    ./nvidia-installer --silent --no-kernel-modules --no-install-libglvnd \
        --no-systemd --no-backup --no-x-check --no-nouveau-check \
        --no-rebuild-initramfs --no-check-for-alternate-installs \
        --opengl-libdir=lib64 --utility-libdir=lib64 \
        --log-file-name="${WORK}/installer.log"
) || { cat "${WORK}/installer.log" >&2; exit 1; }
# The card's own firmware belongs to the kernel's half, which we told the
# installer to leave alone. So put it there ourselves.
install -d -m 0755 "/usr/lib/firmware/nvidia/${DRIVER}"
install -m 0644 "${WORK}"/driver/firmware/*.bin "/usr/lib/firmware/nvidia/${DRIVER}/"
install -D -m 0644 "${WORK}/driver/LICENSE" /usr/share/licenses/nvidia-driver/LICENSE
# An image is replaced as a whole. These two would try to change it in place.
rm -f /usr/bin/nvidia-installer /usr/bin/nvidia-uninstall
rm -rf /var/lib/nvidia "${WORK}"
ldconfig

say "What notices the card"
# After the driver, because its set-up looks whether there is one. Without the
# exclude it would bring the source package and its compilers along.
aq_dnf install --setopt=install_weak_deps=False --exclude=nvidia-open-aurora-dkms aurora-nvidia-egpu
# The start-up ramdisk has no use for a card that may not be there.
cat > /usr/lib/dracut/dracut.conf.d/90-aquarius-mac-nvidia.conf << 'CONF'
omit_drivers+=" nvidia nvidia-modeset nvidia-drm nvidia-uvm "
CONF

cat > /usr/share/aquarius/nvidia.txt << TEXT
# Which NVIDIA driver this image ships. Written by build_files/60-mac-nvidia.sh.
driver=${DRIVER}
kernel=${KERNEL}
TEXT

aq_installed aurora-nvidia-egpu
aq_finish "NVIDIA for a Mac"
