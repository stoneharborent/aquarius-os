#!/usr/bin/bash
# In the virtual computer: why does Touch ID's service fail after the switch?
log() { sed 's/^/REHEARSAL LOG  /'; }
cd /var/rehearsal || exit 1
step="$(cat step 2> /dev/null || echo 1)"
echo $((step + 1)) > step
echo "REHEARSAL STEP ${step}: $(grep ^PRETTY_NAME /etc/os-release), kernel $(uname -r), $(getenforce)"
F=/usr/libexec/aurora-touchid-rearm
{
    echo "-- changed in /etc:"; ostree admin config-diff
    echo "-- the rules that are loaded, that are in /etc, and that came with the system:"
    sha256sum /sys/fs/selinux/policy /etc/selinux/targeted/policy/* /usr/etc/selinux/targeted/policy/*
    echo "-- modules in /etc:"; semodule -l | grep -iE 'aurora|speaker|fprint|asahi'
    echo "-- labels:"; ls -Z /usr/libexec/aurora* /usr/sbin/aurora* 2> /dev/null
    getfattr --absolute-names -n security.selinux "${F}"
    matchpathcon "${F}"
    systemctl status --no-pager -l aurora-touchid-boot.service
    systemctl --failed --no-legend --plain
    journalctl -b --no-pager -o cat | grep -E 'avc: *denied' | sort | uniq -c | sort -rn | awk 'NR <= 25'
} 2>&1 | log
case "${step}" in
1)  # Royce typed `sudo bootc switch` in a terminal. This service runs with other rights
    # (its SELinux domain), so do it with the ones a terminal has.
    echo "this service runs as $(id -Z)" | log
    try='tmp=$(mktemp); id -Z; if chcon -t not_known_here_t "$tmp"; then echo "may use labels it does not know"; else echo "may NOT use labels it does not know"; fi; rm "$tmp"'
    bash -c "${try}" 2>&1 | log
    terminal() { runcon -u unconfined_u -r unconfined_r -t unconfined_t -l s0-s0:c0.c1023 "$@"; }
    if ! terminal true 2>&1 | log || [ "${PIPESTATUS[0]}" -ne 0 ]; then
        echo "a terminal's rights can't be had from here, so without the rules for a moment" | log
        setenforce 0
        terminal() { "$@"; }
    fi
    terminal bash -c "${try}" 2>&1 | log
    terminal env RUST_LOG=bootc=debug bootc switch --transport oci /var/rehearsal/new 2>&1 | grep -iE 'install_t|security context|Queued|error' | log
    setenforce 1
    journalctl -b --no-pager -o cat | grep -E 'avc: *denied.*(mac_admin|install_t|unconfined)' | sort | uniq -c | sort -rn | awk 'NR <= 10' | log
    systemctl reboot ;;
2)  {
        echo "-- which files of the rules differ:"
        diff -rq /usr/etc/selinux /etc/selinux | awk 'NR <= 40'
        ls -la --time-style=full-iso /etc/selinux/targeted /etc/selinux/targeted/policy /usr/etc/selinux/targeted/policy
    } 2>&1 | log
    echo "REHEARSAL END"
    systemctl poweroff ;;
esac
