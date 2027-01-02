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

say "It is MiracleOS, for Macs"
if aq_on_arm; then ok "built for Apple's kind of processor"; else bad "this image is $(uname -m)"; fi
aq_file_has /usr/lib/os-release '^NAME="MiracleOS"$' "it calls itself MiracleOS"
aq_file_has /usr/lib/os-release '^VARIANT="Mac Edition"$' "it is the Mac Edition"
aq_file_has /usr/share/aquarius/image-info.json '"image-name": "aquarius-os-mac(-nvidia)?"' "it knows its own name"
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

say "Gamescope"
# --help needs no screen. It proves the program and every library it wants fit.
gamescope --help > /tmp/gamescope.txt 2>&1 || true
if grep -e '--nested-width' /tmp/gamescope.txt > /dev/null; then ok "it starts: $(rpm -q gamescope)"; else bad "gamescope does not start: $(head -n 3 /tmp/gamescope.txt | tr '\n' ' ')"; fi
# The guide's test uses it.
if command -v vkcube > /dev/null; then ok "vkcube is here to try it with"; else bad "vkcube is missing, and docs/restart/mac.md tells people to run it"; fi

say "Steam and Game Mode"
for pkg in steam aurora-proton fex-emu fex-emu-rootfs-fedora mesa-aurora-fex-guest gamescope-session-steam; do
    if rpm -q "${pkg}" > /dev/null 2>&1; then ok "$(rpm -q "${pkg}")"; else bad "${pkg} is missing"; fi
done
for pkg in aurora-platform power-profiles-daemon; do
    if rpm -q "${pkg}" > /dev/null 2>&1; then bad "${pkg} came in with Steam"; else ok "no ${pkg}"; fi
done
for app in steam aquarius-game-mode aquarius-steam-bigpicture; do
    if [ -s "/usr/share/applications/${app}.desktop" ]; then ok "launcher: ${app}"; else bad "launcher ${app} is missing"; fi
done
for icon in steam aquarius-game-mode; do
    if [ -s "/usr/share/icons/hicolor/48x48/apps/${icon}.png" ]; then ok "icon: ${icon}"; else bad "icon ${icon} is missing"; fi
done
if grep -rliE '^(Name|Comment)=.*Aurora (Play|Proton)' /usr/share/applications > /dev/null; then bad "Aurora's game launcher is in the menu again"; else ok "no Aurora game launcher in the menu"; fi
if [ -s /usr/share/applications/org.miracleos.Games.desktop ] && [ -s /usr/share/icons/hicolor/scalable/apps/org.miracleos.Games.svg ]; then ok "Miracle Games is in the menu, with its icon"; else bad "Miracle Games or its icon is missing"; fi
# Loads the whole window's code. It needs no screen for that.
if python3 -c 'import importlib.machinery as m, importlib.util as u; s = u.spec_from_loader("play", m.SourceFileLoader("play", "/usr/libexec/aurora-steam-native/bin/aurora-play")); p = u.module_from_spec(s); s.loader.exec_module(p); assert p.APP_ID == "org.miracleos.Games"' > /tmp/games.txt 2>&1; then ok "and its program loads"; else bad "Miracle Games does not load: $(tail -n 1 /tmp/games.txt)"; fi
aq_file_has /usr/libexec/aurora-steam-native/prepare-proton 'aquarius-mac-proton-name' "Steam's list says Miracle Proton"
# A pretend Steam, up to the moment when the real one would open. There are no
# snapshots in here, so our program only says that, and Steam has to open anyway.
# What it does on a Mac's disk: test-mac-games-apart.py and rehearse-mac-switch.sh.
PRETEND="$(mktemp -d)"
install -D /dev/null "${PRETEND}/Steam/steamrtarm64/steam"
printf '#!/bin/sh\ncase "$2" in */bash) echo "Steam opens" ;; esac\n' > "${PRETEND}/pages"
chmod +x "${PRETEND}/pages"
HOME="${PRETEND}" AURORA_STEAM_ROOT="${PRETEND}/Steam" AURORA_USERPAGES_LAUNCHER="${PRETEND}/pages" AURORA_STEAM_CONSOLE_LOG="${PRETEND}/log" \
    AURORA_STEAM_PROTON=0 AURORA_STEAM_GAMEMODE=0 /usr/bin/steam > "${PRETEND}/said" 2>&1 || true
if grep "Steam's games stay as they are for now.*this disk has no snapshots" "${PRETEND}/said" > /dev/null; then ok "before Steam opens, its games leave the hourly snapshots"; else bad "Steam's start does not look after the games: $(tail -n 2 "${PRETEND}/said" | tr '\n' ' ')"; fi
if grep 'Steam opens' "${PRETEND}/log" > /dev/null; then ok "and Steam opens, whatever comes of that"; else bad "Steam would not open: $(tail -n 2 "${PRETEND}/said" "${PRETEND}/log" | tr '\n' ' ')"; fi
rm -rf "${PRETEND}"
# A plain copy, because a container refuses to start one that may ask for smooth timing.
cp --preserve=mode /usr/bin/aquarius-gamescope /tmp/gamescope-copy
AQ_GAMESCOPE=/tmp/gamescope-copy /usr/libexec/aquarius-mac-gamescope --help > /tmp/gamescope-mac.txt 2>&1 || true
if grep -e '--prefer-drm' /tmp/gamescope-mac.txt > /dev/null; then ok "Game Mode's gamescope starts, and can be told where the screen is"; else bad "Game Mode's gamescope does not start: $(head -n 3 /tmp/gamescope-mac.txt | tr '\n' ' ')"; fi
if getcap /usr/bin/aquarius-gamescope | grep cap_sys_nice > /dev/null; then ok "and may ask for smooth timing"; else bad "aquarius-gamescope lost cap_sys_nice"; fi
aq_file_has "/usr/lib/systemd/user/gamescope-session-plus@.service.d/10-aquarius-mac.conf" '^ExecStartPre=-/usr/libexec/aquarius-mac-steam-setup$' "Game Mode skips the Steam Machine set-up"
if [ -x /usr/libexec/aquarius-mac-steam-setup ] && HOME=/nobody-here /usr/libexec/aquarius-mac-steam-setup > /dev/null; then ok "and that program runs"; else bad "aquarius-mac-steam-setup does not run"; fi
if AQ_SPEAKERS="$(timeout 60 /ctx/tests/check-mac-speaker-name.sh 2>&1)"; then ok "under the volume slider, Steam can read \"${AQ_SPEAKERS}\""; else bad "the speakers have no readable name for Steam: ${AQ_SPEAKERS}"; fi
aq_file_has /etc/aquarius/login-mode '^mode=desktop$' "the Mac still starts at the login screen"
if [ -d /usr/share/guestos/fex-mesa ]; then ok "the folder for translated games' driver exists"; else bad "/usr/share/guestos/fex-mesa is missing, and a Mac can't make it"; fi
if AQ_MISSING_LIBS="$(ldd /usr/bin/FEX | grep 'not found')"; then bad "the translator misses libraries: ${AQ_MISSING_LIBS}"; else ok "the translator has every library it needs"; fi

say "Touch ID"
for pkg in libfprint fprintd aurora-sep; do
    release="$(rpm -q --queryformat '%{VERSION}-%{RELEASE}' "${pkg}" 2> /dev/null || echo none)"
    from="$("${AQ_DNF}" -C repoquery --installed --queryformat '%{from_repo}\n' "${pkg}" 2> /dev/null | head -n 1 || true)"
    if [ "${release}" != "none" ] && { [ "${from}" = "aurora" ] || [[ "${release}" == *aurora* ]]; }; then
        ok "${pkg} ${release}"
    else
        bad "${pkg} is '${release}' from '${from:-unknown}' and not Aurora's, so it cannot read a Mac's finger"
    fi
done
if [ -n "$(find "${KDIR}" -name 'apple[-_]sep.ko*')" ]; then ok "the driver for the Secure Enclave is here, to be loaded when the Mac is up"; else bad "no apple_sep driver in the kernel's folder"; fi
if grep '/apple[-_]sep\.ko' /tmp/ramdisk.txt > /dev/null; then bad "apple_sep is in the ramdisk, where it would start too early"; else ok "and not in the ramdisk"; fi
for unit in aurora-sep.timer aurora-touchid-rearm.socket; do
    if [ "$(systemctl is-enabled "${unit}" 2> /dev/null)" = "enabled" ]; then ok "${unit} is on"; else bad "${unit} is not switched on"; fi
done
# The kernel looks here for this Mac's own two files. In the image they must be
# links to a place the Mac can write to, never files.
TOUCHID_LINKS="$(find /usr/lib/firmware/apple -type l -lname '/var/lib/aquarius-touchid/apple/*' -printf '%f ')"
if [ "$(wc -w <<< "${TOUCHID_LINKS}")" -ge 2 ]; then ok "links for this Mac's own files: ${TOUCHID_LINKS}"; else bad "the links for Touch ID's files are missing (found: ${TOUCHID_LINKS:-none})"; fi
if [ -e /var/lib/aquarius-touchid ] || compgen -G '/var/lib/aurora-sep-*.bin' > /dev/null; then bad "Touch ID files from the build machine are in the image"; else ok "no Touch ID files in the image itself"; fi

# THE PASSWORD. Whatever happens to the finger, these three must hold in both
# files that every login goes through.
echo "  login rules: $(authselect current --raw 2> /dev/null || echo 'not managed by authselect')"
if authselect check > /dev/null 2>&1; then ok "authselect finds its login rules whole"; else bad "authselect check: $(authselect check 2>&1 | head -n 3 | tr '\n' ' ')"; fi
for file in system-auth password-auth; do
    aq_file_has "/etc/pam.d/${file}" '^auth.*pam_unix\.so' "${file}: the password works"
    aq_file_has "/etc/pam.d/${file}" '^auth +required +pam_deny\.so' "${file}: anything else is refused"
    for module in $(grep -oE 'pam_[a-z0-9_]+\.so' "/etc/pam.d/${file}" | sort -u); do
        if [ -e "/usr/lib64/security/${module}" ] || grep -E "^-.*${module}" "/etc/pam.d/${file}" > /dev/null; then continue; fi
        bad "${file} asks for ${module}, which is not in the image"
    done
done
# The Mac switches the finger on by itself, once it has seen a working reader.
# These are the rules it will have then. The order matters: the finger is only
# asked for by sudo and the administrator windows, and the password comes after.
read -r -a LOGIN < <(authselect current --raw)
authselect test --system-auth "${LOGIN[@]}" with-fingerprint 2>&1 | grep -E '^-?auth' > /tmp/with-finger-auth.txt || true
sed 's/^/    | /' /tmp/with-finger-auth.txt
ORDER="$(grep -oE 'service notin sudo:sudo-i:polkit-1|pam_fprintd\.so|pam_unix\.so|pam_deny\.so' /tmp/with-finger-auth.txt | tr '\n' ',')"
if [ "${ORDER}" = "service notin sudo:sudo-i:polkit-1,pam_fprintd.so,pam_unix.so,pam_deny.so," ]; then ok "with Touch ID on: a finger only where Aurora allows it, and the password still works"; else bad "with Touch ID on, the login rules are not what we expect: ${ORDER}"; fi
# Fedora's base changed these rules too, for how accounts are looked up.
if [ -d /usr/share/aquarius/login-rules-fedora ]; then
    if cmp -s /usr/share/aquarius/login-rules-fedora/nsswitch.conf /usr/share/authselect/vendor/local/nsswitch.conf; then ok "accounts are looked up the way Fedora's base wants it"; else bad "Fedora's own change to nsswitch.conf was lost"; fi
fi

say "Apple's ProRes engine"
if /usr/libexec/aquarius-prores-ffmpeg -hide_banner -encoders 2> /dev/null | grep -c ' prores_v4l2m2m ' > /dev/null; then ok "Aurora's ffmpeg still starts and knows the engine"; else bad "Aurora's ffmpeg does not start, or does not know the engine"; fi
if rpm -q ffmpeg > /dev/null && ! rpm -q ffmpeg-free > /dev/null 2>&1; then ok "the ordinary ffmpeg is still the full one"; else bad "the full ffmpeg was replaced"; fi

say "Dictation"
SPEECH=/usr/share/aquarius/speech/moonshine-base
if (cd "${SPEECH}" && sha256sum --check --quiet --strict SHA256SUMS); then ok "the speech model is whole"; else bad "the speech model is missing or damaged"; fi
for program in vane-dictate eitype; do
    if [ -x "/usr/libexec/aquarius/${program}" ] && "/usr/libexec/aquarius/${program}" --help > /dev/null 2>&1; then ok "${program} starts"; else bad "${program} does not start"; fi
done
# It wants a place for running programs, which a build container doesn't have.
if XDG_RUNTIME_DIR="$(mktemp -d)" systemd-analyze --user verify /usr/lib/systemd/user/aquarius-dictate.service; then ok "aquarius-dictate.service is well-formed"; else bad "aquarius-dictate.service is not well-formed"; fi
# Ask the way a new account would: no settings of its own, only the defaults.
AQ_NEW_HOME="$(mktemp -d)"
as_new_account() { HOME="${AQ_NEW_HOME}" XDG_CONFIG_HOME="${AQ_NEW_HOME}" XDG_RUNTIME_DIR="${AQ_NEW_HOME}" DCONF_PROFILE=user "$@"; }
MEDIA=org.gnome.settings-daemon.plugins.media-keys
DICTATE_AT=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/aquarius-dictate/
if [ "$(as_new_account gsettings get "${MEDIA}" custom-keybindings)" = "['${DICTATE_AT}']" ]; then ok "GNOME knows there is an extra shortcut"; else bad "GNOME does not list the dictation shortcut"; fi
KEY="$(as_new_account gsettings get "${MEDIA}.custom-keybinding:${DICTATE_AT}" binding)"
STARTS="$(as_new_account gsettings get "${MEDIA}.custom-keybinding:${DICTATE_AT}" command)"
if [ "${KEY} ${STARTS}" = "'<Control><Super>d' '/usr/bin/aquarius-dictate'" ]; then ok "Control-Command-D starts dictation"; else bad "the dictation shortcut is ${KEY} ${STARTS}"; fi
# Two things on one shortcut would mean that only one of them works.
as_new_account gsettings list-recursively | grep -iE "<(control|ctrl|primary)><super>d'|<super><(control|ctrl|primary)>d'" | grep -v 'custom-keybinding' > /tmp/same-key.txt || true
if [ -s /tmp/same-key.txt ]; then bad "Control-Command-D already does something: $(head -n 2 /tmp/same-key.txt | tr '\n' ' ')"; else ok "nothing else uses Control-Command-D"; fi
rm -rf "${AQ_NEW_HOME}"
if grep -E '^ *C(ontrol)?-(Super|Win)-d:|^ *(Super|Win)-C(ontrol)?-d:' /usr/share/aquarius/keys/mac.yaml > /dev/null; then bad "the Mac key layout changes Control-Command-D"; else ok "the Mac key layout leaves it alone"; fi

say "Miracle Drive"
if aquarius-sync 2>&1 | grep -c "Miracle Drive" > /dev/null; then ok "its part in the background starts"; else bad "aquarius-sync does not start"; fi
if [ -e /usr/lib/systemd/user/graphical-session.target.wants/aquarius-sync-login.service ]; then ok "and it comes with the desktop, for whoever has signed in"; else bad "nothing starts it"; fi

say "Nothing in the image belongs to Apple"
if [ -e /usr/lib/firmware/vendor ] && [ -n "$(ls -A /usr/lib/firmware/vendor 2> /dev/null)" ]; then
    bad "/usr/lib/firmware/vendor has files in it. Apple's firmware may not be shipped."
else
    ok "no Apple firmware"
fi

say "Starting up"
aq_file_has /etc/sysconfig/update-aura '^AURA_UPDATE_DISABLED=1$' "nothing changes the start-up partition by itself"
if [ "$(systemctl is-enabled bootc-fetch-apply-updates.timer 2> /dev/null || true)" = "masked" ]; then ok "it never updates and restarts by itself"; else bad "Fedora's updater would restart the Mac by itself"; fi
if compgen -G '/usr/lib/efi/grub2/*/EFI/BOOT/grubaa64.efi' > /dev/null; then ok "GRUB is where U-Boot looks for it"; else bad "GRUB is not in EFI/BOOT"; fi
if [ -z "$(ls -A /boot)" ]; then ok "/boot is empty, as an image needs it"; else bad "/boot is not empty: $(ls -A /boot | tr '\n' ' ')"; fi
for unit in aquarius-boot-map.service aquarius-mac-flatpak-graphics.service aquarius-mac-tidy.service aquarius-mac-tidy.timer; do
    if systemd-analyze verify "/usr/lib/systemd/system/${unit}"; then ok "${unit} is well-formed"; else bad "${unit} is not well-formed"; fi
done

if [ -x /usr/libexec/aquarius-mac-convert ] && command -v setfiles findmnt bootc > /dev/null; then ok "the converter has what it needs"; else bad "the converter, or a tool it needs, is missing"; fi
if [ -x /usr/libexec/aquarius-mac-tidy ] && command -v btrfs > /dev/null; then ok "clearing up after it, too"; else bad "aquarius-mac-tidy, or btrfs, is missing"; fi

aq_finish "The finished Mac image"
