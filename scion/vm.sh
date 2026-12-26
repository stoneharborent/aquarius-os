#!/bin/bash
# Boots the kernel of our Mac image with a small Ubuntu disk holding the tests. Run as root.
set -euo pipefail
T="$1"; Q="$2"; IMAGE="$3"; HERE="$(cd "$(dirname "$0")" && pwd)"; W=/mnt/vm; mkdir -p "$W"
podman pull -q "$IMAGE"; c="$(podman create "$IMAGE" true)"
podman cp "$c:/usr/lib/modules" "$W/modules"; podman rm "$c" > /dev/null
K="$(ls "$W/modules" | head -n 1)"; M="$W/modules/$K"; echo "Kernel $K"; ls "$M"
grep -hE 'PAGES=|BLK_DEV_NVME=|CONFIG_EXT4_FS=|PAGE_SHIFT' "$M/config" || true
# --- first small disk in memory: busybox and the drivers for the disk
I="$W/initrd"; mkdir -p "$I/bin" "$I/m"; cp /bin/busybox "$I/bin/busybox"; cp "$HERE/initramfs-init" "$I/init"; chmod +x "$I/init"
: > "$I/modules.list"
mkdir -p "$W/mp/lib/modules"; ln -sfn "$M" "$W/mp/lib/modules/$K"
for want in crc32c-generic nvme ext4 virtio-rng; do
  modprobe -d "$W/mp" -S "$K" --show-depends "$want" 2>&1 || true
done | awk '$1=="insmod"{print $2}' | awk '!s[$0]++' | while read -r f; do
  b="$(basename "$f")"; b="${b%.zst}"; b="${b%.xz}"; b="${b%.gz}"
  case "$f" in *.zst) zstd -dqc "$f";; *.xz) xz -dc "$f";; *.gz) gzip -dc "$f";; *) cat "$f";; esac > "$I/m/$b"
  echo "/m/$b" >> "$I/modules.list"
done
echo "Drivers: $(tr '\n' ' ' < "$I/modules.list")"
( cd "$I" && find . | cpio -o -H newc --quiet | gzip -1 ) > "$W/initrd.gz"
# --- the disk: this very Ubuntu release, small, plus the tests
podman build -q -t scion-root - <<'D'
FROM docker.io/library/ubuntu:24.04
RUN apt-get update -q && apt-get install -y -q --no-install-recommends xvfb dbus-x11 dbus imagemagick iproute2 procps kmod \
  libvulkan1 mesa-vulkan-drivers libgl1 libegl1 libopengl0 libglib2.0-0t64 libsdl2-2.0-0 libfreetype6 libfontconfig1 fonts-dejavu-core libpng16-16t64 libjpeg-turbo8 \
  libcurl4t64 libx11-6 libxtst6 libzstd1 libllvm20 ca-certificates
D
c="$(podman create scion-root true)"; R="$W/rootfs"; mkdir -p "$R"; podman export "$c" | tar -x -C "$R"; podman rm "$c" > /dev/null
cp -a "$T" "$R/t"; cp "$HERE/init" "$R/t/init"; chmod +x "$R/t/init"
printf 'export WAIT=%s LIMIT=%s SCALE=2 XWAIT=25 LIST="%s"\n' "${VMWAIT:-120}" "${VMLIMIT:-900}" "$VMLIST" > "$R/t/vm.env"; echo "${VMEXTRA:-}" >> "$R/t/vm.env"
truncate -s 9G "$W/disk.img"; mkfs.ext4 -q -b 4096 -d "$R" "$W/disk.img"; df -h /mnt
CODE="$(ls /usr/share/AAVMF/AAVMF_CODE.no-secboot.fd /usr/share/AAVMF/AAVMF_CODE.fd 2>/dev/null | head -n 1)"; cp /usr/share/AAVMF/AAVMF_VARS.fd "$W/vars.fd"
timeout "${VMTIME:-7200}" "$Q" -M virt,acpi=off,gic-version=3 -accel tcg,thread=multi -cpu max -smp 4 -m 8G \
  -display none -monitor none -no-reboot -nic none \
  -drive "if=pflash,format=raw,readonly=on,file=$CODE" -drive "if=pflash,format=raw,file=$W/vars.fd" \
  -drive "if=none,id=d,format=raw,file=$W/disk.img" -device nvme,serial=t,drive=d -device virtio-rng-pci \
  -kernel "$M/vmlinuz" -initrd "$W/initrd.gz" -append "console=ttyAMA0 earlycon=pl011,0x9000000 panic=5 loglevel=5" \
  -serial stdio < /dev/null | tr -d '\r' | tee "$W/console.txt" || true
mkdir -p "$W/out"; debugfs -R "rdump /t/out $W" "$W/disk.img" 2>/dev/null || true
cp "$W/console.txt" "$W/out/console.txt"
