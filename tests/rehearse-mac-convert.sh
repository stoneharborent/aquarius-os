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
# shellcheck source=tests/mac-rehearsal.sh
source "$(dirname "$0")/mac-rehearsal.sh"
pretend_disk

echo "== It must refuse a Mac without its start-up file, and change nothing"
mv "${MNT}/boot/efi/m1n1/boot.bin" "${WORK}/boot.bin"
if convert "${IMAGE}" --go; then echo "FAIL: it went ahead" >&2; exit 1; fi
if [ -e "${MNT}/ostree" ] || [ ! -e "${MNT}/boot/loader/entries/fedora.conf" ]; then echo "FAIL: it changed something" >&2; exit 1; fi
mv "${WORK}/boot.bin" "${MNT}/boot/efi/m1n1/boot.bin"

echo "== Only looking must change nothing"
convert "${IMAGE}" --check
if [ -e "${MNT}/ostree" ]; then echo "FAIL: --check changed something" >&2; exit 1; fi

echo "== The real thing"
convert "${IMAGE}" --go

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
t "and squeezes what is written" sh -c 'grep "^[^ ]* /var/home btrfs " /proc/mounts | grep "compress=zstd:1" | grep "subvol=/home"'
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
show_start
cat "${MNT}"/boot/loader/entries/*.conf
put_disk_away

echo "== Starting it in a virtual computer (slow: everything is imitated)"
prepare_vm
start_vm "${WORK}/console.txt"

if ! grep -aq 'REHEARSAL END' "${WORK}/console.txt"; then
    echo "FAIL: it never got to the end. The last lines:" >&2
    tail -n 400 "${WORK}/console.txt" >&2
    exit 1
fi
grep -a 'REHEARSAL' "${WORK}/console.txt"
if grep -aq 'REHEARSAL FAIL' "${WORK}/console.txt"; then exit 1; fi
echo "The converted disk starts, and the account, home folder and Wi-Fi came along."
