#!/usr/bin/bash
# Puts the accent color's few files into the boot ramdisk.
# What they do: /usr/libexec/miracleos-accent-theme.

# 255 means "only when asked for by name". build_files/80-boot-branding.sh asks.
check() { return 255; }

depends() { echo "systemd plymouth"; }

install() {
    local maps=/usr/share/miracleos/accent/plymouth
    inst_multiple bash cp mkdir mv rm sed \
        /usr/libexec/accent-paint /usr/libexec/miracleos-accent-theme \
        "${maps}"/boot-*.png "${maps}/hold.png" "${maps}/bar-fill.png"
    inst_simple "${moddir}/miracleos-accent-boot.service" "${systemdsystemunitdir}/miracleos-accent-boot.service"
    ${SYSTEMCTL} -q --root "${initdir}" add-wants sysinit.target miracleos-accent-boot.service
}
