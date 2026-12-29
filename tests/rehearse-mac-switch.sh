#!/usr/bin/env bash
# ==============================================================================
# Rehearse switching a Mac to another MiracleOS, and going back
# ==============================================================================
# Puts OLD on a pretend Mac disk and starts it in a virtual computer. In there it
# does what a person does: `bootc switch` to NEW, restart, use it, `bootc
# rollback`, restart. In between, NEW clears the old Fedora off the disk
# (aquarius-mac-tidy) and takes Steam's games out of the hourly snapshots
# (aquarius-mac-games-apart), and the person signs in to a pretend Miracle Drive.
# Run by GitHub, never on a real Mac:
#
#     sudo tests/rehearse-mac-switch.sh OLD NEW PICTURES_FOLDER
#
# The person has MiracleOS chosen at the login screen by then, and is logged in by
# themselves at each start. OLD may be from before there was such a choice. It has
# to let them in all the same.
#
# WHAT IT CANNOT SHOW: Apple's hardware, and the download. The new system is laid
# ready on the disk, because the virtual computer has no internet.
# ==============================================================================
set -euo pipefail

OLD="${1:?which image is on the Mac now?}"
NEW_IMAGE="${2:?which image does it switch to?}"
PICTURES="${3:?where should the pictures go?}"
# shellcheck source=tests/mac-rehearsal.sh
source "$(dirname "$0")/mac-rehearsal.sh"
mkdir -p "${PICTURES}"
pretend_disk
convert "${OLD}" --go

echo "== The new system, laid ready on the disk"
DEPLOYED="$(find "${MNT}/ostree/deploy/default/deploy" -mindepth 1 -maxdepth 1 -type d -name '*.0')"
VAR="${MNT}/ostree/deploy/default/var"
podman save --quiet --format oci-dir --output "${WORK}/new" "${NEW_IMAGE}"
podman run --rm --privileged --security-opt label=type:unconfined_t \
    -v "${MNT}:/target" -v "${WORK}/new:/new:ro" "${NEW_IMAGE}" \
    bootc internals ostree-ext container image pull /target/ostree/repo ostree-unverified-image:oci:/new | tail -n 5
# Its big parts are on the disk now, so only the list of them has to come along.
find "${WORK}/new/blobs" -type f -size +2M -delete
mkdir -p "${VAR}/rehearsal"
cp -R "${WORK}/new" "${VAR}/rehearsal/new"
rm -rf "${WORK}/new"
cp "$(dirname "$0")/pretend-drive.py" "${VAR}/rehearsal/"
df -h / "${MNT}"

cat > "${VAR}/rehearsal/steps.sh" << 'INSIDE'
#!/usr/bin/bash
t() {
    if "${@:2}" > /run/rehearsal-said 2>&1; then echo "REHEARSAL OK   $1"; else
        echo "REHEARSAL FAIL $1"
        tail -n 8 /run/rehearsal-said | sed 's/^/REHEARSAL LOG    it said: /'
    fi
}
soon() {            # soon SECONDS COMMAND...  until it works
    local until=$((SECONDS + $1)); shift
    until "$@"; do if [ "${SECONDS}" -gt "${until}" ]; then return 1; fi; sleep 5; done
}
me() { runuser -u tester -- env XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus WAYLAND_DISPLAY=wayland-0 "$@"; }
picture() { echo "REHEARSAL PICTURE $1"; sleep 20; }
status() { me miracleos-desktop status | grep -q '"project"'; }
sound() {
    local failed
    t "the login screen's service runs"     systemctl is-active gdm.service
    t "the home folder is untouched"        grep -q 'still here' /home/tester/note.txt
    failed="$(systemctl --failed --no-legend --plain | awk '{ print $1 }')"
    t "no service failed"                   test -z "${failed}"
    for unit in ${failed}; do journalctl -b --no-pager -o cat -u "${unit}" | tail -n 25 | sed "s/^/REHEARSAL LOG  ${unit}: /"; done
}
running() { bootc status --format json | python3 -c 'import json, sys; print(json.load(sys.stdin)["status"]["booted"]["image"]["imageDigest"])'; }
waiting() { bootc status --format json | python3 -c 'import json, sys; sys.exit(not json.load(sys.stdin)["status"]["staged"])'; }
app() { me systemd-run --user --wait "$@"; }      # with the rights that an app has. What it says is in the journal
# Steam itself would need the internet. A pretend one has what counts: a game and a
# saved game, with their owner, rights and security labels.
apps=/home/tester/.local/share/Steam-ARM64/steamapps
games() { (cd "${apps}" && find common compatdata -name .aquarius -prune -o -printf '%p %u %m %Z\n' | sort && sha256sum common/Game/data compatdata/1/save); }
same_games() { games | diff /var/rehearsal/games -; }
drive="/home/tester/Miracle Drive"
drive_is() { [ "$(me systemctl --user show -P ActiveState aquarius-sync.service)" = "$1" ]; }
at_home() { stat -c '%C %n' "$@" | tee /run/labels; ! grep -v ':user_home_t:' /run/labels > /dev/null; }

cd /var/rehearsal || exit 1
step="$(cat step 2> /dev/null || echo 1)"
echo $((step + 1)) > step
echo "REHEARSAL STEP ${step}: $(grep ^PRETTY_NAME /etc/os-release), kernel $(uname -r)"
case "${step}" in
1)  running > was
    t "GNOME starts, as today"              soon 900 me systemctl --user is-active org.gnome.Shell@user.service
    sleep 60; picture 1-before
    sound
    t "the system of today is kept"         ostree admin pin 0
    # One second, as it is, is too short to choose anything.
    t "the start menu waits ten seconds"    unshare -m sh -c 'mount -o remount,rw /boot && echo "set timeout=10" > /boot/grub2/custom.cfg'
    t "it switches"                         bootc switch --transport oci /var/rehearsal/new
    t "the new one waits for a restart"     waiting
    /usr/libexec/aquarius-boot-map | sed 's/^/REHEARSAL LOG  /'
    # What the gear at the login screen writes down.
    systemctl stop accounts-daemon
    printf '[User]\nSession=miracleos\nSystemAccount=false\n' > /var/lib/AccountsService/users/tester
    systemctl reboot ;;
2)  running > now
    t "it is another system"                sh -c '! cmp -s was now'
    t "MiracleOS starts"                    soon 1200 me systemctl --user is-active miracleos-desktop.service
    t "the desktop answers"                 soon 600 status
    t "on top of GNOME's engine"            me systemctl --user is-active org.gnome.Shell@aquarius.service
    t "it didn't fall on the way"           test "$(me systemctl --user show -P NRestarts miracleos-desktop.service)" = 0
    sleep 60; picture 2-miracleos
    t "nothing odd in the start options"    sh -c '! grep -q miracle_accent /proc/cmdline'
    sound
    me journalctl --user -b --no-pager -o cat -u miracleos-desktop.service | tail -n 15 | sed 's/^/REHEARSAL LOG  /'
    t "the disk squeezes what is written"   sh -c 'grep "^[^ ]* /sysroot btrfs " /proc/mounts | grep "compress=zstd:1" | grep "subvol=/root"'
    # Going back comes after this, so it also shows that the version to go back to
    # is still whole.
    t "it makes room on the disk"           systemctl start aquarius-mac-tidy.service
    journalctl -b --no-pager -o cat -u aquarius-mac-tidy.service | sed 's/^/REHEARSAL LOG  /'
    t "the old Fedora is gone"              sh -c '[ ! -e /sysroot/usr ] && [ ! -e /sysroot/var ]'
    t "nothing is left to clear"            sh -c '/usr/libexec/aquarius-mac-tidy | grep "tidy already"'
    t "the desktop kept running"            status
    app mkdir -p "${apps}/common/Game" "${apps}/compatdata/1" /home/tester/.steam
    app ln -s "${apps%/*}" /home/tester/.steam/root
    app bash -c "head -c 20M /dev/urandom > '${apps}/common/Game/data'; echo 'level 3' > '${apps}/compatdata/1/save'"
    games > games; sed 's/^/REHEARSAL LOG  /' games
    me /usr/libexec/aquarius-snapshots status | sed 's/^/REHEARSAL LOG  /'
    t "Steam's games leave the snapshots"   app --unit=games-apart /usr/libexec/aquarius-mac-games-apart
    journalctl -b --no-pager -o cat _SYSTEMD_USER_UNIT=games-apart.service | sed 's/^/REHEARSAL LOG  /'
    t "nothing about them changed"          same_games
    t "without a Drive, nothing of it runs" drive_is inactive
    systemd-run --quiet --unit=pretend-drive python3 -I /var/rehearsal/pretend-drive.py 8787 /run/arrived
    t "somebody signs in to a Drive"        soon 120 app sh -c 'echo a-good-password | aquarius-sync login --server http://127.0.0.1:8787 --email mara@example.com --password-stdin'
    t "it starts as with the desktop"       me systemctl --user start aquarius-sync-login.service
    t "what is in the Drive comes"          soon 300 grep "first light" "${drive}/Dawn/notes.txt"
    app sh -c "echo 'take two' > '${drive}/Dawn/more.txt'"
    t "what is made here goes there"        soon 120 grep "take two" /run/arrived/more.txt
    t "its folder is a part of its own"     test "$(stat -c %i "${drive}")" = 256
    t "with the labels of a home folder"    at_home "${drive}" "${drive}/Dawn/notes.txt"
    echo "REHEARSAL LOG  its memory, in bytes: $(me systemctl --user show -P MemoryCurrent aquarius-sync.service)"
    t "a snapshot is taken"                 me /usr/libexec/aquarius-snapshots now rehearsal
    kept="$(printf '%s\n' /home/.snapshots/*/snapshot | sort -V | tail -n 1)"
    t "the saved game is in it"             grep "level 3" "${kept}${apps#/home}/compatdata/1/save"
    t "the game is not"                     sh -c "[ -d '${kept}${apps#/home}/common' ] && [ ! -e '${kept}${apps#/home}/common/Game' ]"
    t "the Drive is not"                    sh -c "[ -d '${kept}${drive#/home}' ] && [ ! -e '${kept}${drive#/home}/Dawn' ]"
    t "aq says so"                          sh -c "HOME=/home/tester /usr/libexec/aquarius-snapshots status | grep -c \"Steam's games are left out\|Your Miracle Drive is left out\" | grep -x 2"
    # As far as the Drive can tell, this is Game Mode.
    mkdir -p /run/user/1000/systemd/user
    printf '[Service]\nExecStart=/usr/bin/sleep infinity\n' > /run/user/1000/systemd/user/gamescope-session-plus@pretend.service
    me systemctl --user daemon-reload
    me systemctl --user start gamescope-session-plus@pretend.service
    me systemctl --user restart aquarius-sync.service
    t "it stays out of Game Mode"           drive_is inactive
    t "it goes back"                        bootc rollback
    systemctl reboot ;;
3)  running > back
    t "it is the system from before"        cmp was back
    t "Steam's games are here as well"      same_games
    t "and what came from the Drive"        grep "first light" "${drive}/Dawn/notes.txt"
    t "it lets the person in, with GNOME"   soon 900 me systemctl --user is-active org.gnome.Shell@user.service
    sleep 60; picture 3-back
    sound
    ostree admin status | sed 's/^/REHEARSAL LOG  /'
    echo "REHEARSAL END"
    systemctl poweroff ;;
esac
INSIDE
cat > "${DEPLOYED}/etc/systemd/system/aquarius-rehearsal.service" << 'UNIT'
[Unit]
After=multi-user.target gdm.service NetworkManager.service
[Service]
Type=oneshot
ExecStart=/usr/bin/bash /var/rehearsal/steps.sh
StandardOutput=tty
StandardError=tty
TTYPath=/dev/ttyAMA0
UNIT
mkdir -p "${DEPLOYED}/etc/systemd/system/graphical.target.wants"
ln -s ../aquarius-rehearsal.service "${DEPLOYED}/etc/systemd/system/graphical.target.wants/"
# The login prompt on that line would hang up on everybody who writes to it.
ln -s /dev/null "${DEPLOYED}/etc/systemd/system/serial-getty@ttyAMA0.service"
# Nobody is there to type a password. AquariusOS takes an automatic login away at
# every start (aquarius-login-mode), so this puts it back, just before GDM reads it.
cat > "${VAR}/rehearsal/login.sh" << 'INSIDE'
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
# Everything is imitated here, the graphics too. GNOME gives up after a minute and a half.
mkdir -p "${DEPLOYED}/etc/systemd/user.conf.d"
printf '[Manager]\nDefaultTimeoutStartSec=20min\n' > "${DEPLOYED}/etc/systemd/user.conf.d/slow.conf"
chmod -R a+rX "${DEPLOYED}/etc/systemd/user.conf.d"
show_start
put_disk_away

echo "== Starting it in a virtual computer (slow: everything is imitated)"
prepare_vm
QEMU+=(-device "virtio-gpu-pci,xres=1280,yres=800" -qmp "unix:${WORK}/qmp,server=on,wait=off")

# Takes a picture of the pretend screen whenever the inside asks for one.
photographer() {
    python3 - "${WORK}" "${PICTURES}" << 'PY'
import json, pathlib, re, socket, sys, time
work, pictures = map(pathlib.Path, sys.argv[1:])
done = set()
began = None
while True:
    time.sleep(3)
    said = b"".join(p.read_bytes() for p in work.glob("console-*.txt"))
    wanted = re.findall(rb"REHEARSAL PICTURE ([\w-]+)", said)
    # The second start from its first moment, for the start menu.
    if (work / "console-2.txt").exists():
        began = began or time.time()
        if time.time() - began < 60:
            wanted.append(b"2-start-%02d" % (time.time() - began))
    for name in wanted:
        if name in done:
            continue
        done.add(name)
        try:
            with socket.socket(socket.AF_UNIX) as s:
                s.settimeout(30)
                s.connect(str(work / "qmp"))
                s.recv(4096)
                file = str(pictures / f"{name.decode()}.png")
                for ask in ({"execute": "qmp_capabilities"}, {"execute": "screendump", "arguments": {"filename": file, "format": "png"}}):
                    s.sendall(json.dumps(ask).encode())
                    print("picture", name.decode(), s.recv(4096).decode().strip(), flush=True)
        except OSError as error:
            print("no picture:", error, flush=True)
PY
}
photographer &
CAMERA=$!
export BOOT_TIMEOUT=5400           # the first start takes most of an hour
for start in 1 2 3; do
    echo "-- start ${start}, $(date -u +%H:%M)"
    start_vm "${WORK}/console-${start}.txt"
    grep -a 'REHEARSAL' "${WORK}/console-${start}.txt" || true
    if ! grep -aq "REHEARSAL STEP ${start}:" "${WORK}/console-${start}.txt"; then break; fi
done
kill "${CAMERA}" 2> /dev/null || true
cp "${WORK}"/console-*.txt "${PICTURES}/"

if ! grep -aq 'REHEARSAL END' "${WORK}"/console-*.txt; then
    echo "FAIL: it never got to the end. The last lines:" >&2
    tail -q -n 200 "${WORK}/console-${start}.txt" >&2
    exit 1
fi
if grep -aq 'REHEARSAL FAIL' "${WORK}"/console-*.txt; then exit 1; fi
echo "It switches to the new system, and back to the old one."
