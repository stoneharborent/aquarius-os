#!/usr/bin/bash
# ==============================================================================
# Mac step 1c — compile NVIDIA's driver for an Apple Mac
# ==============================================================================
# Runs ONLY for the NVIDIA version of the Mac image (Containerfile.mac with
# NVIDIA=1), and in a stage of its own that is thrown away afterwards. The
# compilers never reach the image. Step 60-mac-nvidia.sh installs the result.
#
# WHO NEEDS IT. A Mac with Thunderbolt and an NVIDIA card in a box beside it.
#
# WHY WE COMPILE IT OURSELVES. The PC image gets a ready-made driver from
# Universal Blue, and nobody makes one for Aurora's kernel. Aurora's own package
# compiles it on the Mac, which needs a system that can be written to. Ours
# can't be. So it happens here.
#
# TWO SOURCES, and both follow whatever kernel this image has:
#
#   the driver   Aurora's package `nvidia-open-aurora-dkms`: NVIDIA's own open
#                driver with Aurora's changes for Apple's chips.
#   the kernel   Aurora ships the kernel without the parts needed to compile
#                against it. We fetch the source of exactly the version in this
#                image, take the settings out of the finished kernel, and read
#                the list of what it offers to drivers back out of it too
#                (mac-symvers.py).
#
# A driver that does not fit its kernel can crash the Mac, so the end of this
# script compares ours with the drivers Aurora built together with the kernel.
#
# Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

OUT=/out
WORK=/var/tmp/nvidia-build
KERNEL="$(aq_kernel_version)"
KDIR="/usr/lib/modules/${KERNEL}"
RECIPES=https://github.com/aurora-silicon/fedora-aurora.git
mkdir -p "${WORK}" "${OUT}/modules"

say "The compilers, and Aurora's version of NVIDIA's driver"
# The list Aurora builds its kernel with, without the parts for Rust.
aq_dnf install --setopt=install_weak_deps=False \
    clang llvm lld make gcc bc bison flex openssl openssl-devel \
    elfutils-libelf-devel dwarves perl python3 git-core diffutils \
    nvidia-open-aurora-dkms
aq_installed clang lld nvidia-open-aurora-dkms
DRIVER="$(rpm -q --queryformat '%{VERSION}' nvidia-open-aurora-dkms)"
echo "  kernel ${KERNEL}"
echo "  driver ${DRIVER}"

# ------------------------------------------------------------------------------
# The source of exactly this kernel
# ------------------------------------------------------------------------------
# Aurora's recipe says which source each release was made from. The newest
# change that still has our release number is the one it was built with.
say "Finding the source of ${KERNEL}"
VERSION="$(rpm -q --queryformat '%{VERSION}' kernel-aurora-core)"
RELEASE="$(rpm -q --queryformat '%{RELEASE}' kernel-aurora-core)"
SPEC=packages/kernel-aurora/kernel-aurora.spec
git clone --quiet --filter=blob:none --no-checkout "${RECIPES}" "${WORK}/recipes"
RECIPE=""
while read -r change; do
    git -C "${WORK}/recipes" show "${change}:${SPEC}" > "${WORK}/kernel.spec"
    if grep -qx "Version: ${VERSION}" "${WORK}/kernel.spec" \
        && grep -qx "Release: ${RELEASE%%.*}%{?dist}.aurora" "${WORK}/kernel.spec"; then
        RECIPE="${change}"
        break
    fi
done < <(git -C "${WORK}/recipes" log --format=%H -- "${SPEC}")
if [ -z "${RECIPE}" ]; then
    echo "AQUARIUS ERROR: Aurora's recipes have no kernel ${VERSION}-${RELEASE}." >&2
    echo "                Look at ${SPEC} in" >&2
    echo "                ${RECIPES} — has the layout changed?" >&2
    exit 1
fi
git -C "${WORK}/recipes" show "${RECIPE}:sources.json" > "${WORK}/sources.json"
read -r SOURCE_URL SOURCE_SHA256 SOURCE_COMMIT < <(python3 - "${WORK}/sources.json" << 'PY'
import json
import sys


def find(node):
    if isinstance(node, dict):
        if 'source_url' in node.get('kernel-aurora', {}):
            return node['kernel-aurora']
        node = list(node.values())
    for child in node if isinstance(node, list) else []:
        if found := find(child):
            return found


kernel = find(json.load(open(sys.argv[1])))
print(kernel['source_url'], kernel['sha256'], kernel['commit'])
PY
)
echo "  recipe ${RECIPE}"
echo "  source ${SOURCE_COMMIT}"
if grep -qx "%global commit ${SOURCE_COMMIT}" "${WORK}/kernel.spec"; then
    ok "Aurora's recipe and its list of sources agree"
else
    bad "Aurora's recipe and its list of sources name different kernels"
fi
curl -fsSL --retry 3 -o "${WORK}/linux.tar.gz" "${SOURCE_URL}"
echo "${SOURCE_SHA256}  ${WORK}/linux.tar.gz" | sha256sum --check --strict -
mkdir "${WORK}/linux"
tar -xzf "${WORK}/linux.tar.gz" -C "${WORK}/linux" --strip-components=1
rm "${WORK}/linux.tar.gz"

# ------------------------------------------------------------------------------
# Make that source look the way it did when the kernel was built
# ------------------------------------------------------------------------------
say "Preparing the kernel source"
if grep -q '^CONFIG_MODVERSIONS=y' "${KDIR}/config"; then
    echo "AQUARIUS ERROR: this kernel now checks a fingerprint for everything a" >&2
    echo "                driver uses (CONFIG_MODVERSIONS), and mac-symvers.py" >&2
    echo "                cannot supply those." >&2
    exit 1
fi
# Aurora adds the release to the name this way too. Without it the driver would
# say it is for a different kernel, and be refused.
#
# CONFIG_RUST is empty HERE only, so that make does not also build the kernel's
# Rust parts, which this driver has no use for. The settings file keeps it on.
export ARCH=arm64
MAKE_KERNEL=(make -C "${WORK}/linux" -j"$(nproc)" LLVM=1 "LOCALVERSION=-${RELEASE}.aarch64" CONFIG_RUST=)
cp "${KDIR}/config" "${WORK}/linux/.config"
"${MAKE_KERNEL[@]}" olddefconfig
# Only facts about the compilers may differ: which version, and Rust's absence.
diff <(grep CONFIG_ "${KDIR}/config" | sort) <(grep CONFIG_ "${WORK}/linux/.config" | sort) \
    | grep '^[<>]' | grep -vE 'CONFIG_(RUST|[A-Z]+_VERSION|[A-Z]+_VERSION_TEXT|BINDGEN|PAHOLE)' > "${WORK}/settings.txt" || true
if [ -s "${WORK}/settings.txt" ]; then
    bad "the kernel's settings changed on the way (< in the image, > here):"
    head -n 40 "${WORK}/settings.txt" >&2
else
    ok "the settings are those of the kernel in this image"
fi
"${MAKE_KERNEL[@]}" modules_prepare
python3 -I "$(dirname "$0")/mac-symvers.py" "${KDIR}" > "${WORK}/linux/Module.symvers"
echo "  the kernel offers $(wc -l < "${WORK}/linux/Module.symvers") things to drivers"

# ------------------------------------------------------------------------------
# The driver
# ------------------------------------------------------------------------------
say "Compiling NVIDIA's driver ${DRIVER}"
cp -a "/usr/src/nvidia-open-aurora-${DRIVER}" "${WORK}/driver"
# nvidia-peermem is for network cards in data centres.
make -C "${WORK}/driver" -j"$(nproc)" modules \
    LLVM=1 CC=clang LD=ld.lld TARGET_ARCH=aarch64 IGNORE_CC_MISMATCH=1 \
    KERNEL_UNAME="${KERNEL}" SYSSRC="${WORK}/linux" SYSOUT="${WORK}/linux" \
    NV_EXCLUDE_KERNEL_MODULES=nvidia-peermem

MODULES=(nvidia nvidia-modeset nvidia-drm nvidia-uvm)
for name in "${MODULES[@]}"; do
    llvm-strip --strip-debug -o "${OUT}/modules/${name}.ko" "${WORK}/driver/${name}.ko"
done
echo "${DRIVER}" > "${OUT}/driver-version"
echo "${KERNEL}" > "${OUT}/kernel-version"
install -m 0644 /usr/share/licenses/nvidia-open-aurora-dkms/COPYING "${OUT}/COPYING"

# ------------------------------------------------------------------------------
# Does it fit?
# ------------------------------------------------------------------------------
# The kernel compares two things before it loads a driver: the "vermagic" text,
# and the size of the record that describes a driver, which moves with the
# settings. Aurora built these two drivers together with the kernel.
say "Comparing with a driver Aurora built"
record_size() { llvm-readelf --sections --wide "$1" | awk '/gnu\.linkonce\.this_module /{for (i = 1; i < NF; i++) if ($i == "PROGBITS") print $(i + 3)}'; }
THEIRS="$(find "${KDIR}/kernel/drivers" -name 'nouveau.ko' -print -quit)"
MAGIC="$(modinfo -F vermagic "${THEIRS}")"
SIZE="$(record_size "${THEIRS}")"
echo "  theirs: ${MAGIC} / ${SIZE}"
for name in "${MODULES[@]}"; do
    magic="$(modinfo -F vermagic "${OUT}/modules/${name}.ko")"
    size="$(record_size "${OUT}/modules/${name}.ko")"
    if [ -n "${SIZE}" ] && [ "${magic}" = "${MAGIC}" ] && [ "${size}" = "${SIZE}" ]; then
        ok "${name} matches"
    else
        bad "${name} is '${magic}' / '${size}'"
    fi
done

# Everything the driver uses has to be offered by the kernel or by another part
# of the driver. depmod knows how to find out.
install -d "${KDIR}/extra/nvidia"
cp "${OUT}"/modules/*.ko "${KDIR}/extra/nvidia/"
depmod --errsyms --filesyms "${KDIR}/System.map" "${KERNEL}" 2>&1 | tee "${WORK}/depmod.txt"
if grep nvidia "${WORK}/depmod.txt" > /dev/null; then
    bad "the driver asks for things this kernel does not have (lines above)"
else
    ok "everything the driver asks for exists"
fi

aq_finish "NVIDIA's driver for a Mac"
