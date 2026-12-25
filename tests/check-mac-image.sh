#!/usr/bin/bash
# ==============================================================================
# Is the FINISHED Mac image right?
# ==============================================================================
# Every build step checks its own work. This looks once more at the end, because
# a later step can undo an earlier one: a package that drags Fedora's graphics
# drivers back in, for example. It runs inside the image and changes nothing.
#
#     podman run --rm -v ./tests:/ctx/tests:ro -v ./build_files:/ctx/build_files:ro \
#         IMAGE /ctx/tests/check-mac-image.sh
#
# What it can NOT tell you is whether a Mac starts with it. Only a Mac can.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source /ctx/build_files/aq-lib.sh

say "It is AquariusOS, for Macs"
if aq_on_arm; then ok "built for Apple's kind of processor"; else bad "this image is $(uname -m)"; fi
aq_file_has /usr/lib/os-release '^NAME="AquariusOS"$' "it calls itself AquariusOS"
aq_file_has /usr/lib/os-release '^VARIANT="Mac Edition"$' "it is the Mac Edition"
aq_file_has /usr/share/aquarius/image-info.json '"image-name": "aquarius-os-mac"' "it knows its own name"
for pkg in aurora-release aurora-logos aurora-firstboot; do
    if rpm -q "${pkg}" > /dev/null 2>&1; then bad "${pkg} came in after all"; else ok "no ${pkg}"; fi
done

say "The list of packages is sound"
rpm -qa > /dev/null 2> /tmp/rpm-errors.txt || true
if [ -s /tmp/rpm-errors.txt ]; then bad "rpm complains about its own list: $(head -n 3 /tmp/rpm-errors.txt | tr '\n' ' ')"; else ok "every package's signature is good"; fi
if compgen -G '/usr/share/aurora-flatpak-gl/repo/refs/heads/runtime/org.freedesktop.Platform.GL.aurora/aarch64/*' > /dev/null; then ok "the Flatpak graphics driver says which version it is"; else bad "no fingerprint for the Flatpak graphics driver"; fi

say "The kernel and the ramdisk"
KERNEL="$(aq_kernel_version)"
KDIR="/usr/lib/modules/${KERNEL}"
aq_file_has /usr/share/aquarius/kernel.txt "^kernel=${KERNEL}\$" "the kernel is the one step 11 chose (${KERNEL})"
if [ "$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -printf .)" = "." ]; then ok "there is only one"; else bad "there is more than one kernel folder"; fi
for f in vmlinuz initramfs.img dtb-abi modules.dep; do
    if [ -s "${KDIR}/${f}" ]; then ok "${f}"; else bad "${KDIR}/${f} is missing or empty"; fi
done
lsinitrd "${KDIR}/initramfs.img" > /tmp/ramdisk.txt 2> /dev/null || true
# The Mac's disk needs these two drivers before anything can be read from it.
# Either is fine: a file in the ramdisk, or built into the kernel itself.
for driver in nvme-apple apple-mailbox; do
    if grep -q "/${driver}\.ko" "${KDIR}/modules.builtin"; then
        ok "driver ${driver}: built into the kernel"
    elif grep -q "/${driver}\.ko" /tmp/ramdisk.txt; then
        ok "driver ${driver}: in the ramdisk"
    else
        bad "driver ${driver} is neither in the kernel nor in the ramdisk"
    fi
done
# What brings Apple's firmware to the Wi-Fi chip.
for want in 'load-aurora-firmware' 'admit-peripherals' 'ostree-prepare-root'; do
    if grep -qE "${want}" /tmp/ramdisk.txt; then ok "in the ramdisk: ${want}"; else bad "NOT in the ramdisk: ${want}"; fi
done

# An AMD graphics card in a Thunderbolt box needs all three. The RX 7900 XTX,
# the card Aurora tested on Macs, is the one looked for ("gc_11_0_0").
say "An external AMD graphics card finds what it needs"
if grep -q '/amdgpu\.ko' "${KDIR}/modules.dep"; then ok "its driver, in the kernel"; else bad "the kernel has no amdgpu driver"; fi
if compgen -G '/usr/lib/firmware/amdgpu/gc_11_0_0_pfp.bin*' > /dev/null; then ok "its firmware"; else bad "no firmware for AMD cards (amd-gpu-firmware)"; fi
if compgen -G '/usr/share/vulkan/icd.d/radeon_icd*.json' > /dev/null; then ok "its Vulkan driver"; else bad "no Vulkan driver for AMD cards"; fi

say "Apple's hardware still has Aurora's drivers"
for pkg in mesa-aurora-dri-drivers mesa-aurora-vulkan-drivers speakerguardd-v2 aurora-audio aurora-vendor-firmware NetworkManager bluez mutter gnome-shell; do
    release="$(rpm -q --queryformat '%{VERSION}-%{RELEASE}' "${pkg}" 2> /dev/null || echo none)"
    vendor_repo="$("${AQ_DNF}" -C repoquery --installed --queryformat '%{from_repo}\n' "${pkg}" 2> /dev/null | head -n 1 || true)"
    if [ "${release}" = "none" ]; then
        bad "${pkg} is not installed"
    elif [ "${vendor_repo}" = "aurora" ] || [[ "${release}" == *aurora* ]]; then
        ok "${pkg} ${release}"
    else
        bad "${pkg} ${release} came from '${vendor_repo:-unknown}' and not from Aurora"
    fi
done
for pkg in mesa-dri-drivers mesa-vulkan-drivers kernel-core; do
    # By exact name: Aurora's package "provides" Fedora's name too.
    if rpm -qa --queryformat '%{NAME}\n' | grep -x "${pkg}" > /dev/null; then bad "Fedora's ${pkg} is here as well"; else ok "no Fedora ${pkg}"; fi
done

say "Nothing in the image belongs to Apple"
if [ -e /usr/lib/firmware/vendor ] && [ -n "$(ls -A /usr/lib/firmware/vendor 2> /dev/null)" ]; then
    bad "/usr/lib/firmware/vendor has files in it. Apple's firmware may not be shipped."
else
    ok "no Apple firmware"
fi

say "Starting up"
aq_file_has /etc/sysconfig/update-aura '^AURA_UPDATE_DISABLED=1$' "nothing changes the start-up partition by itself"
if compgen -G '/usr/lib/efi/grub2/*/EFI/BOOT/grubaa64.efi' > /dev/null; then ok "GRUB is where U-Boot looks for it"; else bad "GRUB is not in EFI/BOOT"; fi
if [ -z "$(ls -A /boot)" ]; then ok "/boot is empty, as an image needs it"; else bad "/boot is not empty: $(ls -A /boot | tr '\n' ' ')"; fi
for unit in aquarius-boot-map aquarius-mac-flatpak-graphics; do
    if systemd-analyze verify "/usr/lib/systemd/system/${unit}.service"; then ok "${unit}.service is well-formed"; else bad "${unit}.service is not well-formed"; fi
done

if [ -x /usr/libexec/aquarius-mac-convert ] && command -v setfiles findmnt bootc > /dev/null; then ok "the converter has what it needs"; else bad "the converter, or a tool it needs, is missing"; fi

aq_finish "The finished Mac image"
