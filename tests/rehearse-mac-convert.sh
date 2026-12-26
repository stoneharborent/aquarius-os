#!/usr/bin/env bash
# ==============================================================================
# Rehearse turning Aurora's Fedora into AquariusOS, on a pretend Mac disk
# ==============================================================================
# Makes a disk image laid out the way Aurora's installer does it, converts it
# with aquarius-mac-convert, then starts the result in a virtual computer and
# looks at it from the inside. Run by GitHub, never on a real Mac:
#
#     sudo tests/rehearse-mac-convert.sh IMAGE
#
# WHAT IT CANNOT SHOW: Apple's hardware. The virtual computer has no Wi-Fi chip,
# no Apple disk and no m1n1. It shows that the disk is right and that everything
# after the start menu works.
# ==============================================================================
set -euo pipefail

IMAGE="${1:?which image?}"
WORK="${WORK:-/var/tmp/aquarius-rehearsal}"
MNT="${WORK}/mnt"
DISK="${WORK}/disk.raw"
KERNEL="7.3.0-pretend"

cleanup() {
    umount -R "${MNT}" 2> /dev/null || true
    if [ -n "${LOOP:-}" ]; then losetup -d "${LOOP}" 2> /dev/null || true; fi
}
trap cleanup EXIT

rm -rf "${WORK}"
mkdir -p "${MNT}"

echo "== A pretend Mac disk"
truncate -s 45G "${DISK}"
sgdisk -n 1:0:+500M -t 1:ef00 -c 1:EFI -n 2:0:+1G -t 2:8300 -c 2:Boot -n 3:0:0 -t 3:8300 -c 3:Root "${DISK}" > /dev/null
LOOP="$(losetup --find --show --partscan "${DISK}")"
udevadm settle
mkfs.vfat -F 32 -n EFI "${LOOP}p1" > /dev/null
mkfs.ext4 -q -L boot "${LOOP}p2"
mkfs.btrfs -q -L fedora "${LOOP}p3"
udevadm settle
ROOT_UUID="$(blkid -s UUID -o value "${LOOP}p3")"
BOOT_UUID="$(blkid -s UUID -o value "${LOOP}p2")"
ESP_UUID="$(blkid -s UUID -o value "${LOOP}p1")"
ESP_PART="$(blkid -s PARTUUID -o value "${LOOP}p1")"

mount "${LOOP}p3" "${MNT}"
btrfs -q subvolume create "${MNT}/root"
btrfs -q subvolume create "${MNT}/home"
umount "${MNT}"
mount -o subvol=root "${LOOP}p3" "${MNT}"
mkdir -p "${MNT}"/{boot,home,etc/aurora,etc/NetworkManager/system-connections,"usr/lib/modules/${KERNEL}",var}
mount "${LOOP}p2" "${MNT}/boot"
mkdir "${MNT}/boot/efi"
mount "${LOOP}p1" "${MNT}/boot/efi"
mount -o subvol=home "${LOOP}p3" "${MNT}/home"

echo "== Pretend Fedora on it"
E="${MNT}/etc"
printf 'NAME="Fedora Linux"\nID=fedora\nVERSION_ID=45\n' > "${E}/os-release"
printf 'format=1\nroot_uuid=%s\nboot_uuid=%s\nroot_subvolume=root\n' "${ROOT_UUID}" "${BOOT_UUID}" > "${E}/aurora/image-layout"
echo 1 > "${MNT}/usr/lib/modules/${KERNEL}/dtb-abi"
cat > "${E}/fstab" << FSTAB
UUID=${ROOT_UUID} / btrfs subvol=root,compress=zstd:1 0 0
UUID=${ROOT_UUID} /home btrfs subvol=home,compress=zstd:1 0 0
UUID=${BOOT_UUID} /boot ext4 defaults 1 2
UUID=${ESP_UUID} /boot/efi vfat umask=0077,shortname=winnt 0 2
FSTAB
HASH="$(openssl passwd -6 rehearsal)"
printf 'root:x:0:0:root:/root:/bin/bash\ntester:x:1000:1000:Test Person:/home/tester:/bin/bash\n' > "${E}/passwd"
printf 'root:!locked::0:99999:7:::\ntester:%s:20000:0:99999:7:::\n' "${HASH}" > "${E}/shadow"
printf 'root:x:0:\nwheel:x:10:tester\ntester:x:1000:\n' > "${E}/group"
printf 'root:::\nwheel:::tester\ntester:!::\n' > "${E}/gshadow"
echo 'tester:524288:65536' | tee "${E}/subuid" > "${E}/subgid"
chmod 0000 "${E}/shadow" "${E}/gshadow"
echo rehearsal-mac > "${E}/hostname"
echo 'LANG=en_US.UTF-8' > "${E}/locale.conf"
ln -s ../usr/share/zoneinfo/America/New_York "${E}/localtime"
printf '[connection]\nid=Pretend Wi-Fi\ntype=wifi\nautoconnect=false\n[wifi]\nssid=Pretend\n' > "${E}/NetworkManager/system-connections/pretend.nmconnection"
chmod 0600 "${E}/NetworkManager/system-connections/pretend.nmconnection"
install -d -o 1000 -g 1000 -m 0700 "${MNT}/home/tester"
echo "still here" > "${MNT}/home/tester/note.txt"
chown 1000:1000 "${MNT}/home/tester/note.txt"

mkdir -p "${MNT}"/boot/{grub2,loader/entries} "${MNT}"/boot/efi/{m1n1,vendorfw,aurora,EFI/BOOT,EFI/fedora}
head -c 3000000 /dev/urandom > "${MNT}/boot/efi/m1n1/boot.bin"
head -c 1000000 /dev/urandom > "${MNT}/boot/efi/vendorfw/firmware.cpio"
head -c 1000 /dev/urandom > "${MNT}/boot/efi/ubootefi.var"
head -c 100000 /dev/urandom > "${MNT}/boot/efi/aurora/stage1.bin"
echo old > "${MNT}/boot/efi/EFI/fedora/grub.cfg"
echo "title Fedora" > "${MNT}/boot/loader/entries/fedora.conf"

convert() {
    podman run --rm --privileged --pid=host --security-opt label=type:unconfined_t \
        -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v "${MNT}:/target:rslave" \
        -e AQ_REHEARSAL=1 -e "AQ_TEST_KERNEL=${KERNEL}" \
        "${IMAGE}" /usr/libexec/aquarius-mac-convert "$1"
}

echo "== It must refuse a Mac without its start-up file, and change nothing"
mv "${MNT}/boot/efi/m1n1/boot.bin" "${WORK}/boot.bin"
if convert --go; then echo "FAIL: it went ahead" >&2; exit 1; fi
if [ -e "${MNT}/ostree" ] || [ ! -e "${MNT}/boot/loader/entries/fedora.conf" ]; then echo "FAIL: it changed something" >&2; exit 1; fi
mv "${WORK}/boot.bin" "${MNT}/boot/efi/m1n1/boot.bin"

echo "== Only looking must change nothing"
convert --check
if [ -e "${MNT}/ostree" ]; then echo "FAIL: --check changed something" >&2; exit 1; fi

echo "== The real thing"
convert --go

echo "== A small test program for the first start"
NEW="$(find "${MNT}/ostree/deploy/default/deploy" -mindepth 1 -maxdepth 1 -type d -name '*.0')"
cat > "${NEW}/etc/aquarius-rehearsal.sh" << 'INSIDE'
#!/usr/bin/bash
t() {
    if "${@:2}" > /run/rehearsal-said 2>&1; then echo "REHEARSAL OK   $1"; else
        echo "REHEARSAL FAIL $1"
        tail -n 5 /run/rehearsal-said | sed 's/^/REHEARSAL LOG    it said: /'
    fi
}
t "it is MiracleOS"            grep -q '^NAME="MiracleOS"$' /etc/os-release
t "it started as an image"      test -e /run/ostree-booted
t "bootc knows what is running" bootc status
t "the account exists"          id tester
t "the account may use sudo"    sh -c 'id -nG tester | grep -qw wheel'
t "the password came along"     sh -c 'echo rehearsal | runuser -u tester -- sudo -S true'
t "the home folder came along"  grep -q 'still here' /home/tester/note.txt
t "it can be written to"        runuser -u tester -- touch /home/tester/new
t "the computer kept its name"  test "$(cat /proc/sys/kernel/hostname)" = rehearsal-mac
t "Wi-Fi came along"            sh -c 'nmcli -t -f NAME connection show | grep -qx "Pretend Wi-Fi"'
t "security labels are on"      test "$(getenforce)" = Enforcing
t "password file label"         sh -c 'ls -Z /etc/shadow | grep -q shadow_t'
t "the login screen is running" systemctl is-active gdm.service
# In the imitated processor, rpm calls hundreds of good signatures BAD. The image
# check looks at the same list on a real one, where all are good. So don't judge
# signatures here.
t "translated games have their driver" sh -c 'test -e /usr/share/guestos/aurora-fex-mesa/.aurora-mesa-commit && test -e /usr/share/guestos/aurora-fex-mesa/usr/lib64/ld-linux-x86-64.so.2'
# The accent color, chosen below before the first start. This is the whole road:
# start menu, kernel option, ramdisk, Plymouth's folder, login screen.
R=/run/plymouth/themes/aquarius
S=/usr/share/plymouth/themes/aquarius
W=/usr/share/pixmaps/fedora_whitelogo_med.png
t "the start menu passed the color on"      grep -qw 'miracleos.accent=F4743B' /proc/cmdline
t "and left nothing of its own word"        sh -c '! grep -q miracle_accent /proc/cmdline'
t "the ramdisk repainted the animation"     sh -c 'journalctl -b -o cat -u miracleos-accent-boot.service | grep -q "painted in #F4743B"'
t "Plymouth took the repainted one"         grep -q 'Theme is /run/plymouth/themes//*aquarius/aquarius.plymouth' /run/plymouth-debug.log
t "the shutdown animation is repainted"     sh -c "! cmp -s $R/shutdown-0001.png $S/shutdown-0001.png || ! cmp -s $R/hold.png $S/hold.png"
t "the login screen's logo is repainted"    mountpoint -q "$W"
t "the login screen may read it"            sh -c "ls -Z $W | grep -q usr_t"
grep -a 'Theme ' /run/plymouth-debug.log | sort -u | sed 's/^/REHEARSAL LOG  /'
findmnt -n /boot | sed 's/^/REHEARSAL LOG  /'
journalctl -b --no-pager -o short-monotonic -u miracleos-accent-boot.service -u plymouth-start.service -u miracleos-accent.service | sed 's/^/REHEARSAL LOG  /'
t "going back to teal works"                aq accent reset
t "the start menu forgot the color"         sh -c '! grub2-editenv list | grep -q miracle_accent'
t "the login screen's logo is teal again"   sh -c "! mountpoint -q $W"
t "choosing a color works"                  aq accent '#4B8DF8'
t "the start menu knows the new color"      sh -c 'grub2-editenv list | grep -qx miracle_accent=miracleos.accent=4B8DF8'
t "it can be asked"                         sh -c '[ "$(aq accent)" = "#4B8DF8" ]'
FAILED="$(systemctl --failed --no-legend --plain | awk '{ print $1 }')"
t "no service failed"           test -z "${FAILED}"
for unit in ${FAILED}; do journalctl -b --no-pager -o cat -u "${unit}" | tail -n 40 | sed "s/^/REHEARSAL LOG  ${unit}: /"; done
if [ -n "${FAILED}" ]; then
    journalctl -b --no-pager -o cat | grep 'avc: *denied' | sort -u | tail -n 15 | sed 's/^/REHEARSAL LOG  /'
    find /var/log/tuned -printf 'REHEARSAL LOG  %M %u %Z %p\n'
fi
echo "REHEARSAL END"
systemctl poweroff
INSIDE
cat > "${NEW}/etc/systemd/system/aquarius-rehearsal.service" << 'UNIT'
[Unit]
After=multi-user.target gdm.service NetworkManager.service
[Service]
Type=oneshot
ExecStart=/usr/bin/bash /etc/aquarius-rehearsal.sh
StandardOutput=tty
StandardError=tty
TTYPath=/dev/ttyAMA0
UNIT
mkdir -p "${NEW}/etc/systemd/system/graphical.target.wants"
ln -s ../aquarius-rehearsal.service "${NEW}/etc/systemd/system/graphical.target.wants/"
# An accent color, as if somebody had chosen it before this start.
mkdir -p "${NEW}/etc/miracleos"
echo '#F4743B' > "${NEW}/etc/miracleos/accent"
grub-editenv "${MNT}/boot/grub2/grubenv" set miracle_accent=miracleos.accent=F4743B
# Show the start on the virtual computer's text line instead of a screen.
# Plymouth writes its log line by line ("stream"). With "file" it only writes it
# when it stops, and by then it may not be allowed to.
sed -i '/^options /{s/ quiet//;s/ rhgb//;s/ splash//;s/$/ earlycon=pl011,0x9000000 console=ttyAMA0 systemd.show_status=1 systemd.default_device_timeout_sec=300 systemd.journald.forward_to_console=1 plymouth.debug=stream:\/run\/plymouth-debug.log/}' "${MNT}"/boot/loader/entries/*.conf
cat "${MNT}"/boot/loader/entries/*.conf
umount -R "${MNT}"
losetup -d "${LOOP}"
LOOP=""

echo "== Starting it in a virtual computer (slow: everything is imitated)"
qemu-system-aarch64 --version | head -n 1
CODE="$(ls /usr/share/AAVMF/AAVMF_CODE.no-secboot.fd /usr/share/AAVMF/AAVMF_CODE.fd 2> /dev/null | head -n 1)"
cp /usr/share/AAVMF/AAVMF_VARS.fd "${WORK}/vars.fd"
if [ -w /dev/kvm ]; then CPU=(-accel kvm -cpu host); else CPU=(-accel "tcg,thread=multi" -cpu max); fi
# acpi=off matters. Computers describe their hardware to Linux in one of two
# ways, ACPI or a "device tree". A Mac uses the second, and Aurora's kernel only
# understands that one. With ACPI on, it starts blind and never says a word.
MACHINE="virt,acpi=off,gic-version=3"
# shellcheck disable=SC2054
QEMU=(qemu-system-aarch64 "${CPU[@]}" -smp 4 -m 6G -display none -monitor none -no-reboot
    -drive "if=pflash,format=raw,readonly=on,file=${CODE}" -drive "if=pflash,format=raw,file=${WORK}/vars.fd"
    -drive "if=none,id=d,format=raw,file=${DISK}" -device nvme,serial=rehearsal,drive=d
    -device virtio-rng-pci -nic none)
# On a Mac, the start-up code also says which partition it came from.
"${QEMU[@]}" -machine "${MACHINE},dumpdtb=${WORK}/machine.dtb"
for name in aurora asahi; do
    fdtput -t s "${WORK}/machine.dtb" /chosen "${name},efi-system-partition" "${ESP_PART}"
done
touch "${WORK}/console.txt"
timeout "${BOOT_TIMEOUT:-2400}" "${QEMU[@]}" -machine "${MACHINE}" -dtb "${WORK}/machine.dtb" \
    -serial "file:${WORK}/console.txt" &
VM=$!
# The kernel's first words take a minute or two. Without them, don't wait 40.
for _ in $(seq 40); do
    if grep -aq 'Linux version' "${WORK}/console.txt" || ! kill -0 "${VM}" 2> /dev/null; then break; fi
    sleep 15
done
if ! grep -aq 'Linux version' "${WORK}/console.txt"; then
    echo "(the kernel said nothing in ten minutes)"
    kill "${VM}" 2> /dev/null || true
fi
wait "${VM}" || echo "(the virtual computer was stopped)"

if ! grep -aq 'REHEARSAL END' "${WORK}/console.txt"; then
    echo "FAIL: it never got to the end. The last lines:" >&2
    tail -n 400 "${WORK}/console.txt" >&2
    exit 1
fi
grep -a 'REHEARSAL' "${WORK}/console.txt"
if grep -aq 'REHEARSAL FAIL' "${WORK}/console.txt"; then exit 1; fi
echo "The converted disk starts, and the account, home folder and Wi-Fi came along."
