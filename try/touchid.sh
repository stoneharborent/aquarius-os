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
1)  bootc switch --transport oci /var/rehearsal/new 2>&1 | tail -n 3 | log
    systemctl reboot ;;
2)  {
        echo "-- which files of the rules differ:"
        diff -rq /usr/etc/selinux /etc/selinux | awk 'NR <= 40'
        ls -la --time-style=full-iso /etc/selinux/targeted /etc/selinux/targeted/policy /usr/etc/selinux/targeted/policy
    } 2>&1 | log
    echo "REHEARSAL END"
    systemctl poweroff ;;
esac
