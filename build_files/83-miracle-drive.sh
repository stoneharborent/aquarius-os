#!/usr/bin/bash
# ==============================================================================
# Miracle Drive's part in the background
# ==============================================================================
# It keeps the folder "Miracle Drive" in step with somebody's own Drive. What people
# see of that is in Files and in Settings, and comes with the desktop.
#
# It runs only for an account that has signed in to a Drive. For everybody else
# these are files on the disk, and nothing more.
#
# The files come ready-made (drive_files/README.md). This step brings the Node that
# runs them, puts them in place, and tries them with a pretend Drive.
#
# So far only the Mac's recipe has this step. Nothing in it is about Macs.
# Guide: docs/restart/drive.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"
UNITS=/usr/lib/systemd/user

say "Node, which runs it"
rpm -qa | LC_ALL=C sort > /tmp/before.txt
aq_dnf install --setopt=install_weak_deps=False nodejs24
rpm -qa | LC_ALL=C sort > /tmp/after.txt
if [ -z "$(LC_ALL=C comm -23 /tmp/before.txt /tmp/after.txt)" ]; then
    ok "no other package changed"
else
    bad "adding Node replaced: $(LC_ALL=C comm -23 /tmp/before.txt /tmp/after.txt | tr '\n' ' ')"
fi
LC_ALL=C comm -13 /tmp/before.txt /tmp/after.txt | xargs -r rpm -q --queryformat '%{SIZE} %{NAME} %{VERSION}\n' \
    | awk '{ all += $1; printf "  %6.1f MB  %s %s\n", $1 / 1e6, $2, $3 } END { printf "  %6.1f MB  in all, as big as it is on the disk\n", all / 1e6 }'

say "Its own files"
cp -a /ctx/drive_files/system/. /
sed -n 2p /usr/lib/aquarius-drive/aquarius-sync.mjs
for program in btrfs busctl miracleos-settings notify-send restorecon systemctl; do
    if aq_have "${program}"; then ok "it finds ${program}"; else bad "${program} is missing, and it uses that"; fi
done

say "When it runs"
for unit in aquarius-sync.service aquarius-sync-login.service; do
    # It wants a place for running programs, which a build container doesn't have.
    if XDG_RUNTIME_DIR="$(mktemp -d)" systemd-analyze --user verify "${UNITS}/${unit}"; then ok "${unit} is well-formed"; else bad "${unit} is not well-formed"; fi
done
# Why that link is in /usr: see aq_unit_is_on_from_usr in aq-lib.sh.
if [ -e "${UNITS}/graphical-session.target.wants/aquarius-sync-login.service" ]; then ok "it starts with the desktop"; else bad "nothing starts it with the desktop"; fi
if compgen -G '/etc/systemd/user/*.wants/aquarius-sync*' > /dev/null; then bad "it is switched on through /etc as well"; else ok "and nothing in /etc has a say in that"; fi
if [ -e "${UNITS}/gamescope-session-plus@.service" ]; then ok "Game Mode has the name by which it stays out of it"; else bad "Game Mode is another unit now, and Miracle Drive would run in it"; fi

say "Trying it, with a pretend Drive"
if /ctx/tests/test-miracle-drive.sh; then ok "it signs in and syncs"; else bad "it doesn't work in this image"; fi

aq_finish "Miracle Drive"
