#!/usr/bin/env bash
# ==============================================================================
# TRY: what fills the MacBook Neo's disk, and what can go?
# ==============================================================================
# Only for the branch try/neo-storage, not for merging. It makes the Neo's disk
# again from the same downloads, in the order it happened there: Aurora's Fedora,
# podman's download, the conversion, the switch to MiracleOS.
#
#     sudo try/neo-storage.sh measure    how much does each part take?
#     sudo try/neo-storage.sh start      clear it in a virtual computer. Does
#                                        everything still start, and go back?
# ==============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=tests/mac-rehearsal.sh
source tests/mac-rehearsal.sh

IMAGES=ghcr.io/stoneharborent/aquarius-os-mac
FIRST="${IMAGES}@sha256:6af1d975da82e7562211e19aca98f5958d3a53836f00da828d3ec63617ff9c33"      # AquariusOS, 25 December
MIRACLE="${IMAGES}@sha256:2b253f72922d8be57aa390d09031cd4c34f559ae95ae403655552835e48b33ac"    # MiracleOS, 26 December
AURORA=https://github.com/aurora-silicon/fedora-aurora/releases/download/payload-fedora-gnome-51449026213/fedora-gnome-build-51449026213.zip
STORE=/var/lib/containers

say()   { echo; echo "== $(date -u +%H:%M) $*"; }
room()  { sync; btrfs filesystem sync "${MNT}"; df -B1 --output=used,avail "${MNT}" | awk -v what="$1" 'NR == 2 { printf "ROOM   %-46s used %6.2f GB, free %6.2f GB\n", what, $1 / 1e9, $2 / 1e9 }'; }
takes() { compsize -b "${@:2}" | awk -v what="$1" '/^TOTAL/ { printf "TAKES  %-46s %6.2f GB on the disk, %6.2f GB unpacked\n", what, $3 / 1e9, $4 / 1e9 }'; }

open_disk() {       # open_disk OPTIONS
    mount -o "subvol=root$1" "${LOOP}p3" "${MNT}"
    mount "${LOOP}p2" "${MNT}/boot"
    mount "${LOOP}p1" "${MNT}/boot/efi"
    mount -o subvol=home "${LOOP}p3" "${MNT}/home"
    # podman keeps its downloads on the pretend disk, as it did on the Neo.
    mkdir -p "${MNT}${STORE}" "${STORE}"
    mount --bind "${MNT}${STORE}" "${STORE}"
    grep "^${LOOP}p3 ${MNT} " /proc/mounts
}
close_disk() {
    umount -R "${STORE}"
    umount -R "${MNT}"
    if grep "^${LOOP}p" /proc/mounts; then echo "FAIL: the disk is still open" >&2; exit 1; fi
}

fedora_disk() {
    say "The Fedora that Aurora's app put on the Neo"
    mkdir -p "${MNT}" "${WORK}/aurora"
    curl -fsSL --retry 5 --parallel --remote-name-all --output-dir "${WORK}/aurora" "${AURORA}".part0{0,1,2}
    (cd "${WORK}/aurora" && sha256sum -c << SUMS
82b7289135c4d976f7c6c685aa399b3be535e94520a37aa5954ada2fdf4acf41  ${AURORA##*/}.part00
a1c76705ba56e39fd2ffa05707adaadf412b6ebef8cb41be916716229747c33d  ${AURORA##*/}.part01
3a3db1b84b5da920f368b2b3d4bd77318b5affad569ec99d152b62aa1ce86391  ${AURORA##*/}.part02
SUMS
    )
    cat "${WORK}"/aurora/*.part0? > "${WORK}/fedora.zip"
    rm "${WORK}"/aurora/*.part0?

    # 100 GB for the system, like the Neo.
    truncate -s 102400000000 "${DISK}"
    sgdisk -n 1:0:+500M -t 1:ef00 -c 1:EFI -n 2:0:+1G -t 2:8300 -c 2:Boot -n 3:0:+97656250K -t 3:8300 -c 3:Root "${DISK}" > /dev/null
    LOOP="$(losetup --find --show --partscan "${DISK}")"
    udevadm settle
    mkfs.vfat -F 32 -n EFI "${LOOP}p1" > /dev/null
    unzip -p "${WORK}/fedora.zip" boot.img | dd of="${LOOP}p2" bs=4M iflag=fullblock status=none
    unzip -p "${WORK}/fedora.zip" root.img | dd of="${LOOP}p3" bs=4M iflag=fullblock conv=sparse status=none
    unzip -q "${WORK}/fedora.zip" 'esp/*' -d "${WORK}"
    rm "${WORK}/fedora.zip"
    udevadm settle
    ESP_PART="$(blkid -s PARTUUID -o value "${LOOP}p1")"

    open_disk ,compress=zstd:1
    btrfs filesystem resize max "${MNT}"
    cp -r "${WORK}"/esp/. "${MNT}/boot/efi/"
    mkdir -p "${MNT}/boot/efi/vendorfw"
    head -c 1000000 /dev/urandom > "${MNT}/boot/efi/vendorfw/firmware.cpio"
    KERNEL="$(ls "${MNT}/usr/lib/modules")"
    cat "${MNT}/etc/fstab" "${MNT}/etc/aurora/image-layout"

    # What its first start asks for: a person.
    E="${MNT}/etc"
    echo 'tester:x:1000:1000:Test Person:/home/tester:/bin/bash' >> "${E}/passwd"
    echo "tester:$(openssl passwd -6 rehearsal):20000:0:99999:7:::" >> "${E}/shadow"
    echo 'tester:x:1000:' >> "${E}/group"
    echo 'tester:!::' >> "${E}/gshadow"
    sed -i 's/^wheel:x:10:.*/wheel:x:10:tester/' "${E}/group"
    echo 'tester:524288:65536' | tee -a "${E}/subuid" >> "${E}/subgid"
    install -d -o 1000 -g 1000 -m 0700 "${MNT}/home/tester"
    echo "still here" > "${MNT}/home/tester/note.txt"
    chown 1000:1000 "${MNT}/home/tester/note.txt"
    room "Fedora"

    say "podman downloads AquariusOS"
    podman pull --quiet "${FIRST}"
    room "+ podman's copy of AquariusOS"

    say "Fedora becomes AquariusOS"
    convert "${FIRST}" --go
    room "+ AquariusOS itself"

    # From here on the Neo ran AquariusOS, which opens the disk without squeezing.
    close_disk
    open_disk ""
}

inside() { podman run --rm --privileged --security-opt label=type:unconfined_t -v "${MNT}:/target" -v "${WORK}/new:/new:ro" "${FIRST}" "$@"; }

# Puts MiracleOS among the systems on the disk, as `bootc switch` does.
fetch_miracle() {
    if [ ! -e "${WORK}/new" ]; then skopeo copy --quiet --preserve-digests "docker://${MIRACLE}" "oci:${WORK}/new"; fi
    inside bootc internals ostree-ext container image pull /target/ostree/repo ostree-unverified-image:oci:/new | tail -n 2 | tee "${WORK}/said"
    COMMIT="$(awk '/^Wrote:/ { print $NF }' "${WORK}/said")"
}

measure() {
    local repo="${MNT}/ostree/repo"
    takes "Fedora" "${MNT}/usr" "${MNT}/etc" "${MNT}/var/cache" "${MNT}/var/log"
    takes "podman's copy" "${MNT}${STORE}/storage"
    takes "AquariusOS, all its layers" "${repo}/objects"
    takes "AquariusOS, what is really used" "${MNT}"/ostree/deploy/default/deploy/*.0

    say "The Neo switches to MiracleOS"
    fetch_miracle
    room "+ MiracleOS (THE NEO TODAY, without its apps)"
    takes "both systems, all their layers" "${repo}/objects"
    inside ostree checkout --repo=/target/ostree/repo -H "${COMMIT}" /target/ostree/look
    takes "MiracleOS, what is really used" "${MNT}/ostree/look"
    takes "both, what is really used" "${MNT}/ostree/look" "${MNT}"/ostree/deploy/default/deploy/*.0

    say "What MiracleOS is made of (unpacked)"
    du -x --si -d 4 "${MNT}/ostree/look/usr" 2> /dev/null | sort -rh | head -n 45 | sed "s|${MNT}/ostree/look||"
    inside bash -c 'rpm -qa --root=/target/ostree/look --queryformat "%{SIZE} %{NAME}\n" | sort -rn | head -n 45' | awk '{ printf "%7.0f MB  %s\n", $1 / 1e6, $2 }'
    rm -rf "${MNT:?}/ostree/look"

    say "If the next version arrives with the folder marked"
    inside bootc internals ostree-ext container image remove --repo /target/ostree/repo oci:/new | tail -n 2
    inside ostree prune --repo=/target/ostree/repo --refs-only | tail -n 3
    room "without MiracleOS again"
    btrfs property set "${repo}/tmp" compression zstd
    fetch_miracle
    room "+ MiracleOS, squeezed as it arrives"

    say "Everything squeezed afterwards"
    time btrfs filesystem defragment -r -czstd "${repo}/objects"
    room "all systems squeezed"
    takes "both systems, all their layers" "${repo}/objects"

    say "The old Fedora and podman's copy cleared"
    umount -R "${STORE}"
    time rm -rf "${MNT:?}/usr" "${MNT:?}/opt" "${MNT:?}/var"
    room "what stays"
}

start() {
    say "The Neo switches to MiracleOS"
    fetch_miracle
    room "THE NEO TODAY, without its apps"
    # Its big parts are on the disk now, so only the list of them has to come along.
    find "${WORK}/new/blobs" -type f -size +2M -delete
    DEPLOYED="$(find "${MNT}/ostree/deploy/default/deploy" -mindepth 1 -maxdepth 1 -type d -name '*.0')"
    VAR="${MNT}/ostree/deploy/default/var"
    mkdir -p "${VAR}/rehearsal"
    cp -R "${WORK}/new" mac_files/system/usr/libexec/aquarius-mac-tidy try/inside.sh "${VAR}/rehearsal/"

    cat > "${DEPLOYED}/etc/systemd/system/aquarius-rehearsal.service" << 'UNIT'
[Unit]
After=multi-user.target gdm.service NetworkManager.service
[Service]
Type=oneshot
ExecStart=/usr/bin/bash /var/rehearsal/inside.sh
StandardOutput=tty
StandardError=tty
TTYPath=/dev/ttyAMA0
UNIT
    mkdir -p "${DEPLOYED}/etc/systemd/system/graphical.target.wants"
    ln -s ../aquarius-rehearsal.service "${DEPLOYED}/etc/systemd/system/graphical.target.wants/"
    ln -s /dev/null "${DEPLOYED}/etc/systemd/system/serial-getty@ttyAMA0.service"
    cat > "${VAR}/rehearsal/login.sh" << 'INSIDE'
[ -e /var/rehearsal/log-in ] || exit 0
sed -i -e '/^AutomaticLogin/d' -e '/^\[daemon\]/a AutomaticLoginEnable=True\nAutomaticLogin=tester' /etc/gdm/custom.conf
INSIDE
    cat > "${DEPLOYED}/etc/systemd/system/rehearsal-login.service" << 'UNIT'
[Unit]
After=aquarius-login-mode.service
Before=display-manager.service
[Service]
Type=oneshot
ExecStart=/usr/bin/bash /var/rehearsal/login.sh
UNIT
    ln -s ../rehearsal-login.service "${DEPLOYED}/etc/systemd/system/graphical.target.wants/"
    mkdir -p "${DEPLOYED}/etc/systemd/user.conf.d"
    printf '[Manager]\nDefaultTimeoutStartSec=20min\n' > "${DEPLOYED}/etc/systemd/user.conf.d/slow.conf"
    chmod -R a+rX "${DEPLOYED}/etc/systemd/user.conf.d"
    show_start
    close_disk
    losetup -d "${LOOP}"
    LOOP=""

    say "Starting it in a virtual computer (slow: everything is imitated)"
    prepare_vm
    QEMU+=(-device "virtio-gpu-pci,xres=1280,yres=800")
    export BOOT_TIMEOUT=5400
    local ended=""
    for start in 1 2 3 4 5 6; do
        say "start ${start}"
        start_vm "${WORK}/console-${start}.txt"
        grep -a 'REHEARSAL' "${WORK}/console-${start}.txt" || true
        if grep -aq 'REHEARSAL END' "${WORK}/console-${start}.txt"; then ended=yes; break; fi
        if ! grep -aq "REHEARSAL STEP ${start}:" "${WORK}/console-${start}.txt"; then break; fi
    done
    if [ -z "${ended}" ]; then
        echo "FAIL: it never got to the end. The last lines:" >&2
        tail -n 250 "${WORK}/console-${start}.txt" >&2
        exit 1
    fi

    say "Is every file on the disk still what it should be?"
    LOOP="$(losetup --find --show --partscan "${DISK}")"
    udevadm settle
    mount -o subvol=root "${LOOP}p3" "${MNT}"
    ls -A "${MNT}"
    room "at the end"
    local system
    system="$(find "${MNT}/ostree/deploy/default/deploy" -mindepth 1 -maxdepth 1 -type d -name '*.0' | head -n 1)"
    mount --bind "${MNT}" "${system}/sysroot"
    chroot "${system}" ostree fsck --quiet --repo=/sysroot/ostree/repo
    btrfs scrub start -B "${MNT}"
    if grep -aq 'REHEARSAL FAIL' "${WORK}"/console-*.txt; then exit 1; fi
    echo "All of it still starts, and goes back."
}

fedora_disk
"$1"
