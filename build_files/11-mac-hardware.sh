#!/usr/bin/bash
# ==============================================================================
# Mac step 1b — everything that knows how to talk to an Apple Mac
# ==============================================================================
# This step runs ONLY in the Mac image (Containerfile.mac). The Intel and AMD
# images never call it.
#
# WHERE IT COMES FROM. The Aurora Silicon project worked out how to run Linux on
# Apple's own chips, and publishes the result as ordinary Fedora packages: a
# kernel, graphics drivers, sound, Wi-Fi, and the small programs a Mac runs
# before Linux starts. We build on those packages the same way the PC images
# build on Fedora's. We do not copy or change their code.
#
# WHAT A MAC DOES WHEN IT STARTS, in the order it happens:
#
#   1. Apple's own start-up code, which we never touch.
#   2. "Aura", in two parts. The first part is put on the Mac by the Aurora
#      installer. The second lives in a file on a small start-up partition,
#      together with a MAP OF THE HARDWARE for every Mac (a "device tree").
#   3. U-Boot, a small program that makes the Mac behave like a PC for a moment.
#   4. GRUB, the same start menu the PC images use.
#   5. Our kernel, out of this image.
#
# ⚠️ AN UPDATE TO THIS IMAGE REPLACES 5 AND NOTHING ELSE. The start-up partition
# belongs to the Mac, not to the image. So the hardware map in 2 can be older
# than the kernel in 5. Aurora promises that this works as long as both have the
# same "DT ABI" number, and this step writes that number down. A small check
# (/usr/libexec/aquarius-boot-map) compares them on the Mac at every start. It
# only looks. NOTHING IN THIS IMAGE CHANGES THE START-UP PARTITION BY ITSELF.
#
# APPLE'S FIRMWARE IS NOT IN HERE. The Wi-Fi chip needs a program that belongs
# to Apple, and we may not give it away. The Aurora installer copies it out of
# the Mac's own macOS, and the ramdisk reads it from there at every start.
#
# WHAT WE DO NOT TAKE. Aurora also publishes `aurora-platform`, which brings its
# own name, logo and first-start questions. This image is AquariusOS, so we take
# `aurora-platform-core` (the hardware half) and name the rest one by one.
#
# Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

MAC_FILES="/ctx/mac_files"
STAMP="/usr/share/aquarius/kernel.txt"
OUR_KEY="${MAC_FILES}/keys/RPM-GPG-KEY-aurora"
BOOTSTRAP="/etc/yum.repos.d/aquarius-aurora-bootstrap.repo"

if ! aq_on_arm; then
    echo "AQUARIUS ERROR: this step is for Macs, and this build machine is $(uname -m)." >&2
    echo "                Containerfile.mac has to be built on an ARM machine." >&2
    exit 1
fi

# Aurora's updater runs whenever its packages are installed, and tries to write
# the start-up partition. There is none in a build. This is its own off switch.
export AURA_UPDATE_DISABLED=1

# ------------------------------------------------------------------------------
# 1. Aurora's software source
# ------------------------------------------------------------------------------
# The first package has to be fetched before the package that brings the signing
# key is there. So the key is kept in our repository (mac_files/keys), checked
# once by hand against the fingerprint Aurora publishes:
#
#   D6C9 7493 3C41 AACE 00AE  3C45 91B6 39B8 C6A7 7AC1
#
# Every package is checked against it. Aurora's own package then replaces this
# temporary source with the permanent one, and the two keys must be identical.
say "Aurora's software source"
AQ_AURORA_URL="https://aurorasilicon.org/fedora-aurora/\$releasever/testing/aarch64"
if [ -n "${AURORA_SNAPSHOT:-}" ]; then
    # Every release of Aurora's keeps its signed list of packages, and the packages
    # stay where that list says. dnf checks both signatures, as it does online.
    # Step 90 takes the list and the override out again: an installed Mac looks at
    # Aurora's own address.
    echo "  as it was in ${AURORA_SNAPSHOT}"
    AQ_AURORA_LIST="/usr/share/aquarius-aurora-snapshot"
    install -d "${AQ_AURORA_LIST}" /etc/dnf/repos.override.d
    curl -fsSL --retry 5 --retry-all-errors \
        "https://github.com/aurora-silicon/fedora-aurora/releases/download/${AURORA_SNAPSHOT}/repository-metadata-${AURORA_SNAPSHOT}.tar.gz" \
        | tar -xz --no-same-owner -C "${AQ_AURORA_LIST}"
    AQ_AURORA_URL="file://${AQ_AURORA_LIST}/\$releasever/testing/aarch64"
    printf '[aurora]\nbaseurl=%s\n' "${AQ_AURORA_URL}" > /etc/dnf/repos.override.d/99-aquarius-snapshot.repo
fi
cat > "${BOOTSTRAP}" << REPO
[aurora-bootstrap]
name=Aurora Silicon for Fedora (first package only)
baseurl=${AQ_AURORA_URL}
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=file://${OUR_KEY}
REPO
aq_dnf install --repo=aurora-bootstrap --repo=fedora --repo=updates aurora-repos
rm -f "${BOOTSTRAP}"
aq_installed aurora-repos
if cmp -s "${OUR_KEY}" /etc/pki/rpm-gpg/RPM-GPG-KEY-aurora; then
    ok "Aurora's signing key is the one we checked"
else
    echo "AQUARIUS ERROR: aurora-repos brought a different signing key from the one" >&2
    echo "                in mac_files/keys. Find out why from Aurora's own website" >&2
    echo "                before changing ours. Do not just copy the new one in." >&2
    exit 1
fi
aq_file_has /etc/yum.repos.d/aurora.repo '^gpgcheck=1$' "every Aurora package is signature-checked"

# ------------------------------------------------------------------------------
# 2. Take Fedora's kernel out
# ------------------------------------------------------------------------------
# A bootable image must hold exactly one kernel, and Fedora's cannot start
# these Macs.
say "Removing Fedora's kernel"
AQ_OLD_KERNELS=()
for pkg in kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra kernel-uki-virt; do
    if rpm -q "${pkg}" > /dev/null 2>&1; then AQ_OLD_KERNELS+=("${pkg}"); fi
done
echo "  taking out: ${AQ_OLD_KERNELS[*]:-nothing}"
if [ "${#AQ_OLD_KERNELS[@]}" -gt 0 ]; then
    aq_dnf remove --no-autoremove "${AQ_OLD_KERNELS[@]}"
fi
# The ramdisk Fedora's build put beside its kernel belongs to no package, so
# the folder outlives it.
rm -rf /usr/lib/modules/*

# ------------------------------------------------------------------------------
# 3. The Mac parts
# ------------------------------------------------------------------------------
AQ_MAC_PACKAGES=(
    # The kernel, and what starts it.
    kernel-aurora kernel-aurora-core kernel-aurora-modules-extra aurora-userpages
    aura uboot-aurora update-aura aurora-bless
    # The hardware services: speaker protection, power, keyboard light, camera.
    aurora-platform-core
    # The Balanced / Power Saver / Performance switch. Named here because two
    # programs can answer for it and only one may be installed. GNOME would pull
    # in the other one; this is the one the PC images use, and the one Aurora's
    # power service is set up for on Fedora.
    tuned-ppd
    # Firmware: programs that LOAD Apple's, and no Apple firmware itself.
    aurora-vendor-firmware aurora-firmware aurora-wifi-firmware aurora-wifisync
    # Graphics, and the same driver for Flatpak apps.
    mesa-aurora-dri-drivers mesa-aurora-vulkan-drivers mesa-aurora-va-drivers
    mesa-aurora-libOpenCL aurora-flatpak-gl
    # Apple's video decoder.
    avd-fw libva-v4l2-request-avd
    # Sound. Without the speaker guard a Mac's speakers can be damaged.
    aurora-audio alsa-ucm-conf-aurora speakerguardd-v2
    # The start-up screen needs one package of logos, and Aurora's would be the
    # one picked. Take the one the PC images have: step 80 puts the Aquarius
    # pictures over it, file by file.
    fedora-logos
    # Settings for particular Macs, the Touch Bar, and Thunderbolt.
    aurora-neo-platform-config aurora-m5-platform-config tiny-dfr bolt
    # Touch ID. The first one starts the Mac's Secure Enclave and brings the
    # rest: Aurora's fingerprint reader driver, the part that makes a password
    # wake Touch ID up again, and the security rules for all of it.
    aurora-sep fprintd fprintd-pam
)
# Aurora's own identity and first-start questions, and an add-on that moves the
# clock around a screen notch (neither of the first two test Macs has one).
# power-profiles-daemon is the other power switch, see tuned-ppd above.
AQ_MAC_NOT_WANTED=(aurora-platform aurora-release aurora-logos aurora-firstboot aurora-gnome-topbar power-profiles-daemon)

say "The kernel, drivers and start-up programs for Apple's chips"
aq_dnf install --allowerasing \
    --exclude="$(IFS=,; echo "${AQ_MAC_NOT_WANTED[*]}")" \
    "${AQ_MAC_PACKAGES[@]}"

# Aurora also rebuilds some of Fedora's packages with fixes for Macs. Some were
# in the base image already, so bring exactly those over to Aurora's version.
say "Moving the packages Aurora has fixed over to its versions"
"${AQ_DNF}" -q repoquery --repo=aurora --queryformat '%{name}\n' | sort -u > /tmp/aq-aurora-names.txt
rpm -qa --queryformat '%{NAME}\n' | sort -u > /tmp/aq-have-names.txt
mapfile -t AQ_SHARED < <(comm -12 /tmp/aq-aurora-names.txt /tmp/aq-have-names.txt)
echo "  ${#AQ_SHARED[@]} installed packages also exist at Aurora"
if [ "${#AQ_SHARED[@]}" -lt 20 ]; then
    bad "Aurora's package list looks wrong (only ${#AQ_SHARED[@]} names in common)"
fi
aq_dnf distro-sync "${AQ_SHARED[@]}"
rm -f /tmp/aq-aurora-names.txt /tmp/aq-have-names.txt

aq_installed "${AQ_MAC_PACKAGES[@]}"
for pkg in "${AQ_MAC_NOT_WANTED[@]}"; do
    if rpm -q "${pkg}" > /dev/null 2>&1; then
        bad "${pkg} came in anyway — see the list in this step for why it must not"
    else
        ok "${pkg} is not here (correct)"
    fi
done

# ------------------------------------------------------------------------------
# 4. The kernel is complete
# ------------------------------------------------------------------------------
say "The kernel"
AQ_KERNEL="$(aq_kernel_version)"
KDIR="/usr/lib/modules/${AQ_KERNEL}"
echo "  ${AQ_KERNEL}"
find /usr/lib/modules -mindepth 1 -maxdepth 1 -printf '  folder: %f\n'
if [ "$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -printf .)" = "." ] && [ -d "${KDIR}" ]; then
    ok "exactly one kernel, in the folder named after it"
else
    bad "/usr/lib/modules must hold ${AQ_KERNEL} and nothing else"
fi
if [ -s "${KDIR}/vmlinuz" ]; then ok "the kernel itself is there"; else bad "${KDIR}/vmlinuz is missing"; fi

AQ_ABI="$(cat "${KDIR}/dtb-abi" 2> /dev/null || true)"
if [[ "${AQ_ABI}" =~ ^[0-9]+$ ]]; then
    ok "it needs hardware maps of DT ABI ${AQ_ABI}"
else
    bad "${KDIR}/dtb-abi does not hold a number, so a Mac could not tell whether an update is safe"
fi

# The two Macs this is being built for, by the names Apple gives the boards.
for mac in "j700|MacBook Neo" "j873s|Mac mini M5 Pro"; do
    maps="$(find "${KDIR}/dtb/apple" -name "*-${mac%%|*}.dtb" 2> /dev/null | tr '\n' ' ')"
    if [ -n "${maps}" ]; then
        ok "hardware map for the ${mac#*|}: ${maps}"
    else
        bad "no hardware map for the ${mac#*|} (${mac%%|*}) in ${KDIR}/dtb/apple"
    fi
done

install -d -m 0755 /usr/share/aquarius
cat > "${STAMP}" << STAMP_TEXT
# Which kernel AquariusOS ships on a Mac.
# Written by build_files/11-mac-hardware.sh. Read back by 90-cleanup.sh and CI.
kernel=${AQ_KERNEL}
source=Aurora Silicon (kernel-aurora)
dt-abi=${AQ_ABI}
STAMP_TEXT
chmod 0644 "${STAMP}"

# ------------------------------------------------------------------------------
# 5. Nothing here may write to the start-up partition by itself
# ------------------------------------------------------------------------------
# On an ordinary Fedora system Aurora's updater refreshes the start-up file each
# time a kernel is installed. Here kernels arrive inside a whole image, so that
# never happens at the right moment, and at the wrong one it could leave the
# older system, the one you go back to when an update is bad, without a map it
# understands. Until our own refresh is written and tested on a real Mac, it is
# switched off, with the switch Aurora's updater reads.
say "Switching off automatic changes to the start-up partition"
AQ_AURA_CONF="/etc/sysconfig/update-aura"
cat >> "${AQ_AURA_CONF}" << 'CONF'

# AquariusOS: the system arrives as a whole image, so this must not run by
# itself. See docs/restart/mac.md before changing it.
AURA_UPDATE_DISABLED=1
CONF
aq_file_has "${AQ_AURA_CONF}" '^AURA_UPDATE_DISABLED=1$' "Aurora's updater is switched off"
# This one repairs boot entries that kernel packages leave behind. Ours are
# written by the image updater, and it must not touch them.
systemctl mask aurora-kernel-install-repair.service
if [ "$(readlink /etc/systemd/system/aurora-kernel-install-repair.service)" = "/dev/null" ]; then
    ok "the boot-entry repair service can never start"
else
    bad "aurora-kernel-install-repair.service is not masked"
fi

# Fedora's own updater downloads a new version and restarts the computer by
# itself, an hour or more after it starts. On a Mac a new version can need a
# newer start-up file first, and only aquarius-boot-map looks at that. So a Mac
# updates when a person asks it to. Masked, so that no preset turns it back on.
systemctl mask bootc-fetch-apply-updates.timer
if [ "$(readlink /etc/systemd/system/bootc-fetch-apply-updates.timer)" = "/dev/null" ]; then
    ok "the Mac never updates and restarts by itself"
else
    bad "bootc-fetch-apply-updates.timer is not masked"
fi

# ------------------------------------------------------------------------------
# 6. GRUB where a Mac looks for it
# ------------------------------------------------------------------------------
# U-Boot starts EFI/BOOT/BOOTAA64.EFI, and that program looks for GRUB in its
# own folder. Fedora only puts GRUB in EFI/fedora. Fedora's own Asahi images
# solve it the same way: put a second copy beside the first.
say "GRUB, where U-Boot will find it"
AQ_GRUB_FOUND=0
for efidir in /usr/lib/efi/grub2/*/EFI; do
    [ -f "${efidir}/fedora/grubaa64.efi" ] || continue
    install -d -m 0755 "${efidir}/BOOT"
    cp -a "${efidir}/fedora/grubaa64.efi" "${efidir}/BOOT/grubaa64.efi"
    ok "copied to ${efidir}/BOOT/grubaa64.efi"
    AQ_GRUB_FOUND=1
done
if [ "${AQ_GRUB_FOUND}" -eq 0 ]; then
    bad "no grubaa64.efi under /usr/lib/efi/grub2 — the Mac would stop before the start menu. What is there:"
    find /usr/lib/efi /usr/lib/bootupd /boot/efi -name '*.efi' -o -name '*.EFI' 2> /dev/null >&2 || true
fi

# ------------------------------------------------------------------------------
# 7. Our own files for the Mac
# ------------------------------------------------------------------------------
say "MiracleOS's own Mac files"
cp -a --no-preserve=ownership "${MAC_FILES}/system/." /
if python3 -B /ctx/tests/test-boot-map.py /usr/libexec/aquarius-boot-map; then
    ok "the start-up check gives the right answer for every case"
else
    bad "tests/test-boot-map.py failed (lines above)"
fi
for unit in aquarius-boot-map aquarius-mac-flatpak-graphics; do
    if [ -e "/usr/lib/systemd/system/multi-user.target.wants/${unit}.service" ] \
        && [ -x "/usr/libexec/${unit}" ]; then
        ok "${unit} runs at every start"
    else
        bad "${unit} is missing or not switched on"
    fi
done
if [ -e /usr/lib/systemd/system/timers.target.wants/aquarius-mac-tidy.timer ] && [ -x /usr/libexec/aquarius-mac-tidy ]; then
    ok "aquarius-mac-tidy runs ten minutes after every start"
else
    bad "aquarius-mac-tidy is missing or not switched on"
fi

# Aurora's package sets up the Flatpak graphics driver as it installs, in /var.
# /var belongs to the Mac, so that work would be lost or go stale. Take it out;
# aquarius-mac-flatpak-graphics does it on the Mac instead.
say "Flatpak's graphics driver"
if [ -d /var/lib/flatpak ]; then find /var/lib/flatpak -mindepth 1 -delete; fi
if [ -d /usr/share/aurora-flatpak-gl/repo/objects ] && [ -x /usr/libexec/aurora-flatpak-gl/aurora-flatpak-gl ]; then
    ok "the driver is in the image, ready for the Mac to set up"
else
    bad "aurora-flatpak-gl does not hold the driver or its tool where we expect them"
fi

# ------------------------------------------------------------------------------
# 8. Touch ID
# ------------------------------------------------------------------------------
# WHERE A FINGER WORKS: the lock screen, `sudo`, and the windows that ask for an
# administrator. THE PASSWORD ALWAYS WORKS TOO, and is the only thing that works
# for the first login after a restart, as on macOS. Those are Aurora's choices,
# and we keep them.
#
# WHAT WE ADD. The reader needs two small files that are different for every
# single Mac. Aurora's tool makes them from the Mac's own factory data, and
# saves them in /usr/lib/firmware, where the kernel looks. In AquariusOS nobody
# can write there. So the tool saves them in /var instead (a setting in
# aurora-touchid-setup.service.d), and links in the image lead the kernel to
# them. The names are in the hardware maps, so they are read from there.
say "Touch ID"
AQ_TOUCHID_DIR="/var/lib/aquarius-touchid"
AQ_TOUCHID_NAMES="$(python3 -B /ctx/build_files/mac-touchid-names.py "${KDIR}/dtb/apple")"
for name in ${AQ_TOUCHID_NAMES}; do
    if [ -e "/usr/lib/firmware/${name}" ]; then
        bad "/usr/lib/firmware/${name} is in the image. It belongs to one single Mac and must not be"
        continue
    fi
    install -d -m 0755 "$(dirname "/usr/lib/firmware/${name}")"
    ln -s "${AQ_TOUCHID_DIR}/${name}" "/usr/lib/firmware/${name}"
    ok "${name} is read from ${AQ_TOUCHID_DIR}"
done
aq_file_has /usr/lib/systemd/system/aurora-touchid-setup.service.d/10-aquarius.conf \
    "^Environment=AURORA_TOUCHID_FIRMWARE_DIR=${AQ_TOUCHID_DIR}\$" "Aurora's tool saves them there"
aq_file_has /usr/sbin/aurora-touchid-setup 'AURORA_TOUCHID_FIRMWARE_DIR' "and still knows that setting"

# THE LOGIN RULES. Aurora has its own copy of Fedora's, changed so that a finger
# counts only in the places above, and so that a password wakes Touch ID up. It
# goes in vendor/local. But Fedora's base for images already has a changed copy
# there, for how accounts are looked up, and Aurora's tool rightly won't touch
# a copy that is not its own. We need both changes. So Fedora's copy moves to a
# folder of ours, and Aurora's tool is told to start from that one.
AQ_RULES="/usr/share/authselect/vendor/local"
AQ_RULES_FEDORA="/usr/share/aquarius/login-rules-fedora"
if [ -e "${AQ_RULES}/.aurora-sep" ]; then
    ok "Aurora's login rules are in place"
else
    echo "  Fedora's own changes to its login rules:"
    diff -r /usr/share/authselect/default/local "${AQ_RULES}" | sed 's/^/    /' || true
    install -d -m 0755 "${AQ_RULES_FEDORA}"
    cp -L --preserve=mode "${AQ_RULES}"/* "${AQ_RULES_FEDORA}/"
    rm -r "${AQ_RULES}"
    AURORA_AUTHSELECT_DEFAULT="${AQ_RULES_FEDORA}" /usr/libexec/aurora/authselect-vendor-local
    if [ -e "${AQ_RULES}/.aurora-sep" ]; then ok "Aurora's changes are on top of Fedora's"; else bad "Aurora's tool did not make its login rules"; fi
fi

# Package scripts may have left things in /boot, which an image must ship empty.
echo "Left in /boot by the packages (removed):"
find /boot -mindepth 1 -maxdepth 2 | sed 's/^/  /'
find /boot -mindepth 1 -delete

aq_finish "The Mac hardware layer"
