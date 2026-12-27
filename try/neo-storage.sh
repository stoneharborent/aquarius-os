#!/usr/bin/env bash
# ==============================================================================
# TRY: what fills the MacBook Neo's disk, and what can go?
# ==============================================================================
# Only for the branch try/neo-storage-6, not for merging. It makes the Neo's disk
# again from the same downloads, in the order it happened there: Aurora's Fedora,
# podman's download, the conversion, the switch to MiracleOS.
#
#     sudo try/neo-storage.sh files      clear it in a virtual computer. Is every
#                                        file the same as before?
#     sudo try/neo-storage.sh touchid    in a virtual computer: switch the way a person
#                                        does. Does Touch ID's service start then?
#     sudo try/neo-storage.sh look       no virtual computer: which files does
#                                        ostree complain about, and what label do
#                                        Touch ID's helpers have?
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

# Runs a command in the first system on the disk, with the disk at /sysroot.
in_system() {
    local system
    system="$(find "${MNT}/ostree/deploy/default/deploy" -mindepth 1 -maxdepth 1 -type d -name '*.0' -print -quit)"
    unshare --mount --propagation private bash -c '
        mount --bind "$1" "$2/sysroot"; mount -t proc proc "$2/proc"; mount --bind /dev "$2/dev"
        chroot "$2" "${@:3}"' - "${MNT}" "${system}" "$@"
}

# Writes down every file of the systems on the disk: contents, rights and labels, and
# what ostree says about it. Read from here, so without the Mac's kernel.
write_down() {      # write_down NAME
    sync; echo 3 > /proc/sys/vm/drop_caches
    (cd "${MNT}/ostree/repo/objects" && find . -type f -print0 | sort -z | xargs -0 sha256sum) > "${WORK}/$1.contents"
    (cd "${MNT}/ostree/repo/objects" && find . -type f -printf '%p %m %U %G %s\n' | sort) > "${WORK}/$1.rights"
    (cd "${MNT}/ostree/repo/objects" && find . -type f -print0 | sort -z | xargs -0 getfattr -d -m - -e hex | awk 'BEGIN { RS = ""; FS = "\n" } { $1 = $1; print }') > "${WORK}/$1.labels"
    in_system ostree fsck --all --quiet --repo=/sysroot/ostree/repo > "${WORK}/$1.fsck-all" 2>&1 || true
    sed -n 's/^.*fsck content object //p' "${WORK}/$1.fsck-all" | sort > "${WORK}/$1.fsck"
    wc -l "${WORK}/$1".* | sed 's/^/WROTE  /'
}

inside() { podman run --rm --privileged --security-opt label=type:unconfined_t -v "${MNT}:/target" -v "${WORK}/new:/new:ro" "${FIRST}" "$@"; }

# Puts MiracleOS among the systems on the disk, as `bootc switch` does.
fetch_miracle() {
    if [ ! -e "${WORK}/new" ]; then skopeo copy --quiet --preserve-digests "docker://${MIRACLE}" "oci:${WORK}/new"; fi
    inside bootc internals ostree-ext container image pull /target/ostree/repo ostree-unverified-image:oci:/new | tail -n 2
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
    cp -R "${WORK}/new" mac_files/system/usr/libexec/aquarius-mac-tidy "try/$1.sh" "${VAR}/rehearsal/"

    mv "${VAR}/rehearsal/$1.sh" "${VAR}/rehearsal/run.sh"
    cat > "${DEPLOYED}/etc/systemd/system/aquarius-rehearsal.service" << 'UNIT'
[Unit]
After=multi-user.target gdm.service NetworkManager.service
[Service]
Type=oneshot
ExecStart=/usr/bin/bash /var/rehearsal/run.sh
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
    if [ "$1" != touchid ]; then say "Every file, before the cleanup"; write_down before; fi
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

    if [ "$1" = touchid ]; then touchid_labels; return; fi
    say "Every file, after the cleanup"
    LOOP="$(losetup --find --show --partscan "${DISK}")"
    udevadm settle
    mount -o subvol=root "${LOOP}p3" "${MNT}"
    ls -A "${MNT}"
    room "at the end"
    takes "every system" "${MNT}/ostree/repo/objects"
    write_down after
    local bad=0 what
    for what in contents rights labels fsck; do
        # Files that are new since then are fine. Each one from before has to be the same.
        if comm -23 <(sort "${WORK}/before.${what}") <(sort "${WORK}/after.${what}") > "${WORK}/different" && [ ! -s "${WORK}/different" ]; then
            echo "SAME      ${what}: all $(wc -l < "${WORK}/before.${what}") lines from before are there, $(wc -l < "${WORK}/after.${what}") now"
        else
            bad=1
            echo "DIFFERENT ${what}: $(wc -l < "${WORK}/different") lines"
            awk 'NR <= 20' "${WORK}/different"
        fi
    done
    echo "What ostree complains about, before and after:"
    awk 'NR <= 12' "${WORK}/before.fsck"; echo ...; awk 'NR <= 12' "${WORK}/after.fsck"

    say "The apps' files"
    in_system ostree fsck --all --repo=/sysroot/ostree/deploy/default/var/lib/flatpak/repo 2>&1 | tail -n 4 || bad=1
    say "The disk itself"
    btrfs scrub start -B "${MNT}" || bad=1
    if grep -aq 'REHEARSAL FAIL' "${WORK}"/console-*.txt; then exit 1; fi
    if [ "${bad}" -ne 0 ]; then echo "FAIL: something is not the same" >&2; exit 1; fi
    echo "Every file is the same as before."
}

touchid_labels() {
    say "Touch ID's helpers on the disk, read from here"
    LOOP="$(losetup --find --show --partscan "${DISK}")"
    udevadm settle
    mount -o subvol=root "${LOOP}p3" "${MNT}"
    mkdir -p "${WORK}/picture"
    local deployed
    for deployed in "${MNT}"/ostree/deploy/default/deploy/*.0; do
        echo "${deployed##*/}: $(grep ^PRETTY_NAME "${deployed}/usr/lib/os-release")"
        getfattr -n security.selinux --absolute-names "${deployed}"/usr/libexec/aurora-{touchid-rearm,sep-load} 2>&1 | grep selinux || true
        if mount -t erofs -o loop,ro "${deployed}/.ostree.cfs" "${WORK}/picture"; then
            (cd "${WORK}/picture" && getfattr -d -m - usr/libexec/aurora-{touchid-rearm,sep-load} 2>&1 | cut -c1-200) || true
            umount "${WORK}/picture"
        fi
    done
    if grep -aq 'aurora-touchid-boot.service loaded failed' "${WORK}"/console-*.txt; then echo "Touch ID's service still fails"; exit 1; fi
    echo "Touch ID's service didn't fail."
}

look() {
    local repo=/sysroot/ostree/repo
    fetch_miracle
    write_down before
    say "Which files does ostree complain about?"
    awk 'NR <= 40' "${WORK}/before.fsck"
    grep -v 'fsck content object' "${WORK}/before.fsck-all" | cut -c1-300 | tail -n 5 || true
    awk -F: '{ print $1 }' "${WORK}/before.fsck" > "${WORK}/bad"
    # shellcheck disable=SC2016  # the $ belong to the shell inside
    in_system bash -c 'for ref in $(ostree refs --repo='"${repo}"'); do ostree ls --repo='"${repo}"' -R -C -X "${ref}" / | sed "s|^|$(echo "${ref}" | tail -c 12) |"; done' > "${WORK}/every-file"
    wc -l "${WORK}/every-file"
    grep -F -f "${WORK}/bad" "${WORK}/every-file" | awk '{ $1 = ""; print }' | sort | uniq -c | sort -rn | awk 'NR <= 40'
    local object
    for object in $(awk 'NR <= 6' "${WORK}/bad"); do
        ls -la "${MNT}/ostree/repo/objects/${object:0:2}/${object:2}".*
        getfattr -d -m - --absolute-names "${MNT}/ostree/repo/objects/${object:0:2}/${object:2}".file || true
    done
    # An object's name is the checksum of its contents, rights and label together. So:
    # with which label would the first three have the name they have?
    grep -o 'security.selinux=0x[0-9a-f]*' "${WORK}/before.labels" | cut -d= -f2 | sort -u > "${MNT}/all-labels"
    for object in $(awk 'NR <= 3' "${WORK}/bad"); do
        # shellcheck disable=SC2016
        in_system bash -c '
            cp --preserve=all "/sysroot/ostree/repo/objects/${1:0:2}/${1:2}.file" /sysroot/probe
            echo "${1:0:12}: as it is: $(ostree checksum /sysroot/probe | cut -c1-12), label $(getfattr -n security.selinux --only-values /sysroot/probe | tr -d "\0")"
            setfattr -x security.selinux /sysroot/probe
            echo "${1:0:12}: without a label: $(ostree checksum /sysroot/probe | cut -c1-12)"
            while read -r label; do
                setfattr -n security.selinux -v "${label}" /sysroot/probe
                if [ "$(ostree checksum /sysroot/probe)" = "$1" ]; then echo "${1:0:12}: RIGHT WITH $(getfattr -n security.selinux --only-values /sysroot/probe | tr -d "\0")"; fi
            done < /sysroot/all-labels
            rm /sysroot/probe' - "${object}" || true
    done

    say "Touch ID's helpers: the label they have on the disk"
    grep -E '/usr/libexec/aurora-(touchid-rearm|sep-load|sep-ready)$' "${WORK}/every-file"
    say "Touch ID's helpers: the rules in the image"
    podman pull --quiet "${MIRACLE}"
    podman run --rm "${MIRACLE}" bash -c '
        cd /etc/selinux/targeted
        count() { for f in policy/policy.* active/policy.kern active/policy.linked; do printf "%-24s %9s bytes, knows Touch ID: %s\n" "$f" "$(stat -c %s "$f")" "$( (bzip2 -dc "$f" 2> /dev/null || cat "$f") | grep -ac aurora_touchid_rearm_exec_t)"; done; }
        grep -rhE "aurora-(touchid-rearm|sep-load)" contexts/files/file_contexts
        semodule -lfull | grep -iE "aurora|fprint|speaker"
        cp -a /etc/selinux /tmp/before
        count; echo "-- after ostree'"'"'s refresh:"; semodule -N --refresh; count
        diff -rq /tmp/before /etc/selinux
        rpm -q bootc ostree selinux-policy-targeted aurora-sep-selinux libsemanage'
    podman run --rm "${FIRST}" bash -c 'echo "-- the first version:"; rpm -q bootc ostree selinux-policy-targeted libsemanage; ls -Z /usr/bin/bootc /usr/bin/ostree; matchpathcon /usr/bin/bootc /usr/bin/ostree' || true
}

fedora_disk
case "$1" in
look) look ;;
*)    start "$1" ;;
esac
