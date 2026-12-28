#!/usr/bin/env bash
# ==============================================================================
# TRY: how much room does each new version of MiracleOS take?
# ==============================================================================
# Only for the branch try/neo-storage-7, not for merging. It makes the Neo's disk
# again from the same downloads, in the order it happened there: Aurora's Fedora,
# podman's download, the conversion, the four test versions, and the cleanup by
# hand after the second one.
#
#     sudo try/neo-storage.sh versions
# ==============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=tests/mac-rehearsal.sh
source tests/mac-rehearsal.sh

IMAGES=ghcr.io/stoneharborent/aquarius-os-mac
FIRST="${IMAGES}@sha256:6af1d975da82e7562211e19aca98f5958d3a53836f00da828d3ec63617ff9c33"      # AquariusOS, 25 December
VERSIONS=(
    2b253f72922d8be57aa390d09031cd4c34f559ae95ae403655552835e48b33ac    # 26 December, 10:31 PM Pacific
    30e315dce64611102b591df693fe6491d38841dfba6781a44bfe26f341f0fe42    # 27 December, noon
    45da8f37f171009f177ee533a1433dbefce8345f56d3d38377fd5066619e15cf    # 27 December, 6:15 PM
    7c42d476f82858318f93640b88aabad975a07dafbc7cd5e127a3500c5bd282f2    # 27 December, 8:49 PM
)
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

# Runs a command as if this were the Neo, in the first system on the disk.
as_neo() {
    local system
    system="$(find "${MNT}/ostree/deploy/default/deploy" -mindepth 1 -maxdepth 1 -type d -name '*.0' -print -quit)"
    unshare --mount --propagation private bash -euc '
        # The cleanup asks for its own view of the disk, and that only works when
        # its "/" is a mount of its own, as it is on the Neo.
        mount --bind "$2" "$2"
        mount --bind "$1" "$2/sysroot"; mount -t proc proc "$2/proc"; mount --bind /dev "$2/dev"
        mount -t tmpfs tmpfs "$2/run"; touch "$2/run/ostree-booted"; mount -t tmpfs tmpfs "$2/tmp"
        cp mac_files/system/usr/libexec/aquarius-mac-tidy try/neo-room.py "$2/tmp/"
        mount --bind "$1/ostree/deploy/default/var" "$2/var"; mkdir -p "$2/var/home"
        mount --bind "$1/home" "$2/var/home"
        chroot "$2" "${@:3}"' - "${MNT}" "${system}" "$@"
}
repo()    { as_neo ostree "$1" --repo=/sysroot/ostree/repo "${@:2}"; }
objects() { (cd "${MNT}/ostree/repo/objects" && find . -type f -printf '%P\t%s\n' | sort); }
tidy()    { say "The cleanup"; time as_neo bash /tmp/aquarius-mac-tidy --yes 2>&1 | grep -v '^$'; }

# Which files are new since the last version, and where do they belong?
whats_new() {       # whats_new NUMBER
    objects > "${WORK}/after"
    comm -13 "${WORK}/before" "${WORK}/after" > "${WORK}/new-$1"
    repo refs --list | sort > "${WORK}/refs-after"
    comm -13 "${WORK}/refs-before" "${WORK}/refs-after" > "${WORK}/refs-new"
    local ref
    while read -r ref; do
        repo ls -R -C "${ref}" / < /dev/null | sed "s|^|$(case "${ref}" in *container/image/*) echo SYSTEM ;; *) echo LAYER ;; esac) |"
    done < "${WORK}/refs-new" > "${WORK}/where"
    python3 -I try/whats-new.py "${WORK}/new-$1" "${WORK}/where"
    mv "${WORK}/after" "${WORK}/before"; mv "${WORK}/refs-after" "${WORK}/refs-before"
}

versions() {
    local number=0 digest
    takes "AquariusOS" "${MNT}/ostree/repo/objects"
    objects > "${WORK}/before"; repo refs --list | sort > "${WORK}/refs-before"
    for digest in "${VERSIONS[@]}"; do
        number=$((number + 1))
        say "Test version ${number} of MiracleOS"
        podman run --rm --privileged --security-opt label=type:unconfined_t -v "${MNT}:/target" "${FIRST}" \
            bootc internals ostree-ext container image pull /target/ostree/repo "ostree-unverified-registry:${IMAGES}@sha256:${digest}" | tail -n 2
        room "+ test version ${number}"
        takes "all systems" "${MNT}/ostree/repo/objects"
        whats_new "${number}"
        if [ "${number}" = 2 ]; then
            # The cleanup also clears podman's downloads. From here on, podman keeps
            # them on this computer and not on the pretend disk.
            umount -R "${STORE}"
            tidy
            podman pull --quiet "${FIRST}"
            room "after the cleanup by hand"
            takes "all systems" "${MNT}/ostree/repo/objects"
        fi
    done
    say "Where the disk stands before MiracleOS cleans up by itself"
    as_neo python3 -I /tmp/neo-room.py
    tidy
    room "after the cleanup by itself"
    takes "all systems" "${MNT}/ostree/repo/objects"
    say "What the report says, and what compsize says"
    as_neo python3 -I /tmp/neo-room.py
    compsize -b "${MNT}/ostree/repo"
    btrfs filesystem usage -b "${MNT}"

    say "What each version added, once it is squeezed"
    for number in 1 2 3 4; do
        (cd "${MNT}/ostree/repo/objects" && cut -f 1 "${WORK}/new-${number}" | xargs compsize -b) |
            awk -v number="${number}" '/^TOTAL/ { disk += $3; plain += $4 } END { printf "ADDED  test version %s: %5.2f GB on the disk, %5.2f GB unpacked\n", number, disk / 1e9, plain / 1e9 }'
    done
}

fedora_disk
versions
