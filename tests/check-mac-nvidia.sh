#!/usr/bin/bash
# ==============================================================================
# Is the NVIDIA half of the FINISHED Mac image right?
# ==============================================================================
# For the NVIDIA version of the Mac image only, after check-mac-image.sh and in
# the same way. It cannot tell you whether a card works. Only a card can.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source /ctx/build_files/aq-lib.sh

KERNEL="$(aq_kernel_version)"
KDIR="/usr/lib/modules/${KERNEL}"
DRIVER="$(sed -n 's/^driver=//p' /usr/share/aquarius/nvidia.txt)"

say "Both halves of the driver are version ${DRIVER:-unknown}"
aq_file_has /usr/share/aquarius/nvidia.txt "^kernel=${KERNEL}\$" "made for the kernel in this image"
for name in nvidia nvidia-modeset nvidia-drm nvidia-uvm; do
    file="$(modinfo -k "${KERNEL}" -n "${name}" 2> /dev/null || true)"
    case "${file}" in
        # It says /lib, which is a link to /usr/lib.
        */"${KERNEL}"/extra/nvidia/*) ok "${name} is where the kernel looks" ;;
        *) bad "the kernel does not find ${name} (${file:-nothing})" ;;
    esac
done
if [ "$(modinfo -k "${KERNEL}" -F version nvidia)" = "${DRIVER}" ]; then ok "the kernel's half"; else bad "the kernel's half is $(modinfo -k "${KERNEL}" -F version nvidia)"; fi
for library in libnvidia-ml libcuda libnvidia-glcore libnvidia-eglcore libGLX_nvidia libEGL_nvidia libnvidia-encode libnvcuvid; do
    file="/usr/lib64/${library}.so.${DRIVER}"
    if [ ! -e "${file}" ]; then
        bad "${file} is missing"
    elif ldd "${file}" 2>&1 | grep 'not found' > /tmp/missing.txt; then
        bad "${library} needs something that is not here: $(tr -s '[:space:]' ' ' < /tmp/missing.txt)"
    else
        ok "${library}"
    fi
done
for program in nvidia-smi nvidia-modprobe; do
    if aq_have "${program}"; then ok "${program}"; else bad "${program} is missing"; fi
done
if compgen -G "/usr/lib/firmware/nvidia/${DRIVER}/gsp_*.bin" > /dev/null; then ok "the card's firmware"; else bad "no firmware for the card"; fi

say "Programs can find it"
if compgen -G '/etc/vulkan/icd.d/nvidia_icd*.json' > /dev/null || compgen -G '/usr/share/vulkan/icd.d/nvidia_icd*.json' > /dev/null; then ok "Vulkan"; else bad "no Vulkan entry"; fi
if [ -s /usr/share/glvnd/egl_vendor.d/10_nvidia.json ]; then ok "OpenGL"; else bad "no OpenGL entry"; fi
if compgen -G '/usr/lib64/gbm/nvidia-drm_gbm.so' > /dev/null; then ok "the desktop"; else bad "no GBM entry, so a desktop cannot use the card"; fi

say "The card is optional"
if [ "$(systemctl is-enabled aurora-nvidia-egpu.service 2> /dev/null)" = "enabled" ]; then ok "the service that looks for a card is on"; else bad "aurora-nvidia-egpu.service is not switched on"; fi
if lsinitrd "${KDIR}/initramfs.img" 2> /dev/null | grep '/nvidia[^/]*\.ko' > /dev/null; then bad "the driver is in the ramdisk"; else ok "the driver is not in the ramdisk"; fi
# Aurora renamed this file from "asahi", and older versions still say that.
if compgen -G '/usr/share/vulkan/icd.d/aurora_icd*.json' > /dev/null || compgen -G '/usr/share/vulkan/icd.d/asahi_icd*.json' > /dev/null; then ok "the Mac's own graphics are still here"; else bad "the Vulkan driver for the Mac's own graphics is gone"; fi
if [ -e /usr/lib64/libGL.so.1 ] && rpm -qf /usr/lib64/libGL.so.1 > /dev/null 2>&1; then ok "OpenGL's switchboard is Fedora's"; else bad "libGL.so.1 was replaced"; fi
for pkg in clang dkms nvidia-open-aurora-dkms; do
    if rpm -q "${pkg}" > /dev/null 2>&1; then bad "${pkg} came along, and is only for compiling the driver"; else ok "no ${pkg}"; fi
done

aq_finish "NVIDIA in the finished Mac image"
