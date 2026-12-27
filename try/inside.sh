#!/usr/bin/bash
# What happens inside the virtual computer, one step per start. See neo-storage.sh.
t() {
    if "${@:2}" > /run/rehearsal-said 2>&1; then echo "REHEARSAL OK   $1"; else
        echo "REHEARSAL FAIL $1"
        tail -n 12 /run/rehearsal-said | sed 's/^/REHEARSAL LOG    it said: /'
    fi
}
soon() {            # soon SECONDS COMMAND...  until it works
    local until=$((SECONDS + $1)); shift
    until "$@"; do if [ "${SECONDS}" -gt "${until}" ]; then return 1; fi; sleep 5; done
}
log() { sed 's/^/REHEARSAL LOG  /'; }
me() { runuser -u tester -- env XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus WAYLAND_DISPLAY=wayland-0 "$@"; }
room() { sync; df -B1 --output=used,avail /sysroot | awk -v what="$1" 'NR == 2 { printf "REHEARSAL ROOM %-34s used %6.2f GB, free %6.2f GB\n", what, $1 / 1e9, $2 / 1e9 }'; }
status() { me miracleos-desktop status | grep -q '"project"'; }
falls() { me systemctl --user show -P NRestarts miracleos-desktop.service; }
running() { bootc status --format json | python3 -c 'import json, sys; print(json.load(sys.stdin)["status"]["booted"]["image"]["imageDigest"])'; }
waiting() { bootc status --format json | python3 -c 'import json, sys; sys.exit(not json.load(sys.stdin)["status"]["staged"])'; }
sound() {
    local failed
    t "the login screen's service runs"     systemctl is-active gdm.service
    t "the home folder is untouched"        grep -q 'still here' /home/tester/note.txt
    failed="$(systemctl --failed --no-legend --plain | awk '{ print $1 }')"
    t "no service failed"                   test -z "${failed}"
    for unit in ${failed}; do journalctl -b --no-pager -o cat -u "${unit}" | tail -n 25 | sed "s/^/REHEARSAL LOG  ${unit}: /"; done
}
miracle() {
    t "MiracleOS starts"                    soon 1200 me systemctl --user is-active miracleos-desktop.service
    t "the desktop answers"                 soon 600 status
    t "it didn't fall on the way"           test "$(falls)" = 0
}

cd /var/rehearsal || exit 1
step="$(cat step 2> /dev/null || echo 1)"
echo $((step + 1)) > step
echo "REHEARSAL STEP ${step}: $(grep ^PRETTY_NAME /etc/os-release), kernel $(uname -r)"
case "${step}" in
1)  running > was
    grep ' btrfs ' /proc/mounts | log
    sound
    t "the system of today is kept"         ostree admin pin 0
    t "it switches"                         bootc switch --transport oci /var/rehearsal/new
    t "the new one waits for a restart"     waiting
    # From now on tester is logged in at each start, to MiracleOS where there is one.
    touch log-in
    systemctl stop accounts-daemon
    printf '[User]\nSession=miracleos\nSystemAccount=false\n' > /var/lib/AccountsService/users/tester
    systemctl reboot ;;
2)  running > now
    t "it is another system"                sh -c '! cmp -s was now'
    grep ' btrfs ' /proc/mounts | log
    miracle
    sound
    ostree admin status | log
    ls -la /sysroot | log
    du -x --si -d 2 /var 2> /dev/null | sort -rh | head -n 20 | log
    room "before"
    SECONDS=0
    echo yes | bash aquarius-mac-tidy 2>&1 | log
    echo "took ${SECONDS} seconds" | log
    room "after"
    t "the old Fedora is gone"              sh -c '! ls -d /sysroot/usr && ! ls -d /sysroot/opt && ! ls -d /sysroot/var'
    t "its settings are still there"        test -e /sysroot/etc/aurora/image-layout
    t "a second time there is nothing to do" sh -c 'bash aquarius-mac-tidy | grep "tidy already"'
    t "the disk can't be written to, as before" sh -c '! touch /sysroot/x'
    t "the desktop kept running"            status
    t "without falling"                     test "$(falls)" = 0
    t "bootc still knows what is running"   bootc status
    t "and both systems are still there"    test "$(ostree admin status | grep -c '^. *default ')" = 2
    sound
    systemctl reboot ;;
3)  running > again
    t "it is MiracleOS again"               cmp now again
    miracle
    sound
    room "next start"
    SECONDS=0
    bash aquarius-mac-tidy --yes 2>&1 | log
    echo "took ${SECONDS} seconds" | log
    t "it goes back"                        bootc rollback
    systemctl reboot ;;
4)  running > back
    t "it is the system from before"        cmp was back
    t "it lets the person in, with GNOME"   soon 900 me systemctl --user is-active org.gnome.Shell@user.service
    sound
    t "and forward again"                   bootc rollback
    systemctl reboot ;;
5)  running > again
    t "it is MiracleOS again"               cmp now again
    ostree admin status | log
    room "with the way back"
    t "the way back isn't held anymore"     ostree admin pin --unpin 1
    t "the way back is given up"            ostree admin undeploy 1
    room "way back given up"
    t "and cleared"                         bootc internals cleanup
    room "and cleared"
    ostree admin status | log
    t "bootc still knows what is running"   bootc status
    systemctl reboot ;;
6)  running > again
    t "it is MiracleOS again"               cmp now again
    miracle
    sound
    room "at the end"
    echo "REHEARSAL END"
    systemctl poweroff ;;
esac
