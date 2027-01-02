# shellcheck shell=bash
# ==============================================================================
# A pretend Mac disk and a virtual computer, for the two rehearsals
# ==============================================================================
# Read in by rehearse-mac-convert.sh (Aurora's Fedora becomes MiracleOS) and
# rehearse-mac-switch.sh (one MiracleOS becomes another, and back). Needs
# administrator rights. It never touches a real Mac.
# ==============================================================================
WORK="${WORK:-/var/tmp/aquarius-rehearsal}"
MNT="${WORK}/mnt"
DISK="${WORK}/disk.raw"
KERNEL="7.3.0-pretend"

cleanup() {
    umount -R "${MNT}" 2> /dev/null || true
    if [ -n "${LOOP:-}" ]; then losetup -d "${LOOP}" 2> /dev/null || true; fi
}
trap cleanup EXIT


# A disk laid out the way Aurora's installer does it, with a pretend Fedora on it.
pretend_disk() {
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
}

convert() {         # convert IMAGE --check, or --go
    podman run --rm --privileged --pid=host --security-opt label=type:unconfined_t \
        -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v "${MNT}:/target:rslave" \
        -e AQ_REHEARSAL=1 -e "AQ_TEST_KERNEL=${KERNEL}" \
        "$1" /usr/libexec/aquarius-mac-convert "$2"
}

# Show the start on the virtual computer's text line instead of a screen.
# Plymouth writes its log line by line ("stream"). With "file" it only writes it
# when it stops, and by then it may not be allowed to.
show_start() { sed -i '/^options /{s/ quiet//;s/ rhgb//;s/ splash//;s/$/ earlycon=pl011,0x9000000 console=ttyAMA0 systemd.show_status=1 systemd.default_device_timeout_sec=300 systemd.journald.forward_to_console=1 plymouth.debug=stream:\/run\/plymouth-debug.log/}' "${MNT}"/boot/loader/entries/*.conf; }

put_disk_away() {
    umount -R "${MNT}"
    losetup -d "${LOOP}"
    LOOP=""
}

prepare_vm() {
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
}

# Starts it once, until it switches itself off or restarts. What it says goes into
# the file named.
start_vm() {        # start_vm CONSOLE_FILE
    local console="$1"
    touch "${console}"
    timeout "${BOOT_TIMEOUT:-2400}" "${QEMU[@]}" -machine "${MACHINE}" -dtb "${WORK}/machine.dtb" \
        -serial "file:${console}" &
    VM=$!
    # The kernel's first words take a minute or two. Without them, don't wait 40.
    for _ in $(seq 40); do
        if grep -aq 'Linux version' "${console}" || ! kill -0 "${VM}" 2> /dev/null; then break; fi
        sleep 15
    done
    if ! grep -aq 'Linux version' "${console}"; then
        echo "(the kernel said nothing in ten minutes)"
        kill "${VM}" 2> /dev/null || true
    fi
    wait "${VM}" || echo "(the virtual computer was stopped)"
}
