#!/usr/bin/bash
# ==============================================================================
# STEP 85 — Snapshots of your files, like Time Machine
# ==============================================================================
# WHAT THIS STEP IS FOR, IN PLAIN ENGLISH
#
# Royce approved this on 2026-12-18 (it was FEATURES 014's deferred "home
# snapshots", waiting on a decision about how long to keep them): every hour,
# the computer takes a frozen, read-only picture of the home folder. Delete a
# file or save over it by mistake, and the version from an hour ago — or
# yesterday, or last month — can be copied back.
#
# It works because AquariusOS installs onto btrfs (step 70 tells the installer
# so), and btrfs can take a snapshot in a fraction of a second, storing only
# what changes afterwards.
#
# ⚠️ IT COVERS YOUR FILES ONLY. The operating system (/usr) already rolls back
# as a whole with bootc — that is what "the old version stays on the disk"
# means in docs/restart/updater.md — so snapshotting it as well would protect
# nothing and cost space.
#
# ⚠️ A SNAPSHOT IS NOT A BACKUP. Same disk. The guide says so on its first page.
#
# WHAT THIS STEP PUTS IN THE IMAGE
#
#   snapper                    the standard Linux snapshot manager, from
#                              Fedora's own repository
#   snapper-timeline.timer     snapper's own hourly "take a snapshot" timer,
#   snapper-cleanup.timer      and its "delete the ones that are too old" timer —
#                              both switched on FROM /usr by links this step makes
#   aquarius-snapshots         our one program for all of it (system_files)
#   aquarius-snapshots-setup   a boot-time service that tells snapper about the
#     .service                 home folder, IF the home folder can be snapshotted
#                              — and otherwise writes down why not, and changes
#                              nothing
#   org.aquariusos.snapshots   the password box's wording for the few jobs that
#     .policy                  change the set-up
#   aq snapshot …              status / list / now / restore / add / remove /
#                              on / off
#
# ⚠️ WHAT THIS STEP DELIBERATELY DOES NOT DO: set up any snapper config in the
# image. A config names a folder on ONE computer's disk; it is made on the
# machine, at boot, by the service. A config baked in here — above all one for
# "/" — would be wrong on every machine. Section 6 fails the build if one
# appears.
#
# Runs after step 5 (which copies in system_files) and nothing here touches the
# kernel, so it sits before step 8 like its neighbours.
#
# Plain-English guide: docs/restart/snapshots.md
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

HELPER="/usr/libexec/aquarius-snapshots"
UNIT="/usr/lib/systemd/system/aquarius-snapshots-setup.service"
UNIT_LINK="/usr/lib/systemd/system/multi-user.target.wants/aquarius-snapshots-setup.service"
POLICY="/usr/share/polkit-1/actions/org.aquariusos.snapshots.policy"
TIMER_DIR="/usr/lib/systemd/system/timers.target.wants"
AQ="/usr/bin/aq"

# ------------------------------------------------------------------------------
# 1. snapper
# ------------------------------------------------------------------------------
say "snapper, the snapshot manager"
# btrfs-progs is already installed by step 20; it is named again so that this
# step does not silently depend on another step's package list. diffutils is
# for `cmp`, which restore uses to skip a snapshot whose copy is identical to
# the file you have now.
aq_dnf install snapper btrfs-progs diffutils
aq_installed snapper btrfs-progs diffutils

if aq_have snapper; then
    ok "snapper is on the PATH"
    echo "  $(snapper --version 2> /dev/null | head -n 1 || echo "snapper --version gave no answer")"
else
    bad "snapper is not on the PATH — nothing would ever take a snapshot"
fi

# Our program reads snapper's answers in its CSV form, with chosen columns.
# Those options arrived in snapper 0.8/0.9; if a future snapper renamed them,
# every 'aq snapshot' command would see "no snapshots" — so ask now.
if aq_output_has 'csvout' snapper --help; then
    ok "this snapper offers --csvout (machine-readable answers, which aq reads)"
else
    bad "snapper --help does not mention --csvout — 'aq snapshot' could not read its answers"
fi
if aq_output_has 'columns' snapper --help; then
    ok "and --columns"
else
    bad "snapper --help does not mention --columns — 'aq snapshot' asks for exact columns"
fi

# create-config copies this template; our settings are then written over it.
if [ -r /usr/share/snapper/config-templates/default ]; then
    ok "snapper's default config template is present"
else
    bad "/usr/share/snapper/config-templates/default is missing — 'create-config' would fail on every machine"
fi

# Ordinary users talk to snapper through its helper, snapperd, over D-Bus. That
# is what lets 'aq snapshot list/now/restore' work with no password.
dbus_found=""
for f in /usr/share/dbus-1/system-services/*[Ss]napper*.service; do
    [ -e "${f}" ] && dbus_found="${f}"
done
if [ -n "${dbus_found}" ]; then
    ok "snapperd is registered with D-Bus (${dbus_found})"
else
    bad "no snapper D-Bus service file — only root could use snapshots, and 'aq snapshot' would fail"
fi

# ------------------------------------------------------------------------------
# 2. ⚠️ snapper's own timers, switched on FROM /usr
# ------------------------------------------------------------------------------
# These two are snapper's units, not ours. They are switched on the AquariusOS
# way — a link shipped in /usr, which every update restores and nothing local
# can lose — rather than with `systemctl enable` (see aq-lib.sh). The links are
# made here rather than shipped in system_files because they point at files
# that only exist once snapper is installed, a few lines above.
#
# snapper-timeline.timer: once an hour, a snapshot of every config that has
#                         TIMELINE_CREATE=yes.
# snapper-cleanup.timer:  once a day (and soon after boot), deletes what the
#                         retention settings say is too old — and, when the disk
#                         is fuller than FREE_LIMIT allows, older ones early.
say "snapper's hourly and cleanup timers, switched on from /usr"
mkdir -p "${TIMER_DIR}"
for timer in snapper-timeline.timer snapper-cleanup.timer; do
    if [ -r "/usr/lib/systemd/system/${timer}" ]; then
        ok "${timer} is part of the snapper package"
        aq_file_has "/usr/lib/systemd/system/${timer}" '^WantedBy=timers.target' \
            "${timer} belongs to timers.target, which every boot reaches"
    else
        bad "/usr/lib/systemd/system/${timer} is missing — the package has changed shape"
    fi
    ln -sfn "../${timer}" "${TIMER_DIR}/${timer}"
    if [ -L "${TIMER_DIR}/${timer}" ] && [ -e "${TIMER_DIR}/${timer}" ]; then
        ok "${timer} is switched on from /usr ($(readlink "${TIMER_DIR}/${timer}"))"
    else
        bad "${TIMER_DIR}/${timer} is missing or dangling — no snapshot would ever be taken (or cleaned up)"
    fi
    if [ -e "/etc/systemd/system/timers.target.wants/${timer}" ]; then
        bad "${timer} is ALSO switched on through /etc — a build step ran 'systemctl enable'. See aq-lib.sh."
    else
        ok "nothing switches ${timer} on through /etc"
    fi
done

# ------------------------------------------------------------------------------
# 3. Our program
# ------------------------------------------------------------------------------
say "aquarius-snapshots, the one program behind all of it"
if [ -x "${HELPER}" ]; then
    ok "${HELPER} is present and runnable"
else
    bad "${HELPER} is missing or not runnable"
fi
if bash -n "${HELPER}" 2> /tmp/aq-snap-sh.txt; then
    ok "it is valid shell"
else
    bad "it has a syntax error:"
    sed 's/^/       /' /tmp/aq-snap-sh.txt
fi
rm -f /tmp/aq-snap-sh.txt

# The retention, read back from the program itself — what a machine will get.
"${HELPER}" settings > /tmp/aq-snap-settings.txt 2>&1 || true
sed 's/^/       /' /tmp/aq-snap-settings.txt
aq_file_has /tmp/aq-snap-settings.txt '^TIMELINE_CREATE=yes$' "hourly snapshots are on by default"
aq_file_has /tmp/aq-snap-settings.txt '^TIMELINE_CLEANUP=yes$' "and old ones are cleaned up"
aq_file_has /tmp/aq-snap-settings.txt '^TIMELINE_LIMIT_HOURLY=[0-9]+-[0-9]+$' \
    "hourly retention is a RANGE (so free-space cleanup can trim it)"
aq_file_has /tmp/aq-snap-settings.txt '^TIMELINE_LIMIT_YEARLY=0$' "no yearly snapshots (a year of deleted video would never free)"
aq_file_has /tmp/aq-snap-settings.txt '^FREE_LIMIT=0\.[0-9]+$' \
    "a free-space floor is set — the setting that keeps snapshots from filling the disk"
aq_file_has /tmp/aq-snap-settings.txt '^ALLOW_GROUPS=wheel$' \
    "administrators may list, take and restore without a password"
aq_file_has /tmp/aq-snap-settings.txt '^SYNC_ACL=yes$' \
    "and snapper opens the .snapshots folder to them, so Files can browse it"
rm -f /tmp/aq-snap-settings.txt

# ⚠️ THE CHECK THAT EXERCISES THE CODE. Restore never overwrites, picks the
# right version, and the boot-time setup never touches a home folder it cannot
# snapshot — proved against a fake snapper and a pretend folder tree.
say "The snapshot logic really works (against a fake snapper)"
if [ -r /ctx/tests/test-snapshots.sh ]; then
    if bash /ctx/tests/test-snapshots.sh "${HELPER}"; then
        ok "tests/test-snapshots.sh passed against the copy in this image"
    else
        bad "tests/test-snapshots.sh FAILED — see the lines above"
    fi
else
    bad "/ctx/tests/test-snapshots.sh is missing"
fi

# ------------------------------------------------------------------------------
# 4. The boot-time service, switched on from /usr
# ------------------------------------------------------------------------------
say "The boot-time set-up service"
if [ -r "${UNIT}" ]; then
    ok "${UNIT} is installed"
else
    bad "${UNIT} is missing — no machine would ever have its home folder snapshotted"
fi
aq_file_has "${UNIT}" "^ExecStart=${HELPER} boot-setup\$" "it runs our program's boot-setup"
aq_file_has "${UNIT}" '^Type=oneshot$' "it runs once and finishes"
if grep -q '^\[Install\]' "${UNIT}"; then
    bad "${UNIT} has an [Install] section — an invitation to 'systemctl enable', which writes to /etc"
else
    ok "it has no [Install] section (switched on by a link in /usr instead)"
fi
# aq_unit_is_on_from_usr only knows graphical.target; this one hangs off
# multi-user.target, so the same checks are written out (as step 69 does).
if [ -L "${UNIT_LINK}" ] && [ -e "${UNIT_LINK}" ]; then
    ok "aquarius-snapshots-setup.service is switched on from /usr ($(readlink "${UNIT_LINK}"))"
else
    bad "${UNIT_LINK} is missing or dangling — the service would never start"
fi
if [ -e /etc/systemd/system/multi-user.target.wants/aquarius-snapshots-setup.service ]; then
    bad "aquarius-snapshots-setup is ALSO switched on through /etc — see aq-lib.sh"
else
    ok "nothing switches it on through /etc"
fi
if aq_have systemd-analyze; then
    if systemd-analyze verify "${UNIT}" > /tmp/aq-snap-verify.txt 2>&1; then
        ok "systemd reads the unit file without complaint"
    else
        echo "  note   systemd-analyze verify said (often noise inside a build container):"
        sed 's/^/         /' /tmp/aq-snap-verify.txt
    fi
    rm -f /tmp/aq-snap-verify.txt
fi

# ------------------------------------------------------------------------------
# 5. The password box, and `aq snapshot`
# ------------------------------------------------------------------------------
say "The password box for changing the set-up"
aq_file_has "${POLICY}" 'org.aquariusos.snapshots.manage' "the polkit action exists"
aq_file_has "${POLICY}" "org.freedesktop.policykit.exec.path\">${HELPER}<" \
    "it is bound to our program, so pkexec shows its own wording"
aq_file_has "${POLICY}" '<allow_active>auth_admin_keep</allow_active>' \
    "it asks for an administrator's password (and remembers it for a few minutes)"
if python3 -c 'import sys, xml.dom.minidom; xml.dom.minidom.parse(sys.argv[1])' "${POLICY}" 2> /dev/null; then
    ok "the policy file is well-formed XML (polkit silently ignores one that is not)"
else
    bad "${POLICY} is not well-formed XML — polkit would ignore it"
fi
if aq_have pkexec; then
    ok "pkexec is present ('aq snapshot add/remove/on/off' use it)"
else
    bad "pkexec is missing — nobody could change the snapshot set-up"
fi

say "The 'aq snapshot' commands"
aq_file_has "${AQ}" '^    snapshot \| snapshots\)$' "'aq snapshot' is wired into the aq command"
aq_file_has "${AQ}" 'aq snapshot restore FILE' "'aq snapshot' is in aq's own help"
for word in status list now restore add remove off; do
    aq_file_has "${AQ}" "^        ${word}( \||\))" "'aq snapshot ${word}' is there"
done
if bash -n "${AQ}" 2> /tmp/aq-sh.txt; then
    ok "aq is still valid shell"
else
    bad "aq has a syntax error:"
    sed 's/^/       /' /tmp/aq-sh.txt
fi
rm -f /tmp/aq-sh.txt

# ------------------------------------------------------------------------------
# 6. ⚠️ Nothing machine-specific is baked in
# ------------------------------------------------------------------------------
# A snapper config names a folder on one computer. Above all there must be no
# "root" config: the operating system is rolled back by bootc, and snapper
# trying to snapshot a read-only /usr would fail every hour for ever.
say "No snapper config is baked into the image"
found=0
for f in /etc/snapper/configs/*; do
    [ -e "${f}" ] || continue
    found=1
    bad "the image ships a snapper config ($(basename "${f}")) — configs are made on the machine, at boot"
done
if [ "${found}" -eq 0 ]; then
    ok "no snapper config in the image (each machine makes its own)"
fi
if [ -r /etc/sysconfig/snapper ]; then
    if grep -Eq '^SNAPPER_CONFIGS="[^"]+' /etc/sysconfig/snapper; then
        bad "/etc/sysconfig/snapper already lists configs: $(grep '^SNAPPER_CONFIGS=' /etc/sysconfig/snapper)"
    else
        ok "/etc/sysconfig/snapper lists no configs yet"
    fi
fi
if [ -e /var/home/.snapshots ]; then
    bad "/var/home/.snapshots exists in the image — snapper would refuse to set up on a fresh install"
else
    ok "no /var/home/.snapshots in the image"
fi

# Information only: a file-name search index (plocate's updatedb) would list
# every file in every snapshot. AquariusOS does not ship plocate today.
if [ -r /etc/updatedb.conf ]; then
    if grep -q '\.snapshots' /etc/updatedb.conf; then
        ok "updatedb skips .snapshots folders"
    else
        echo "  note   /etc/updatedb.conf does not skip .snapshots — 'locate' would list every snapshot's copy"
    fi
fi

aq_finish "Snapshots of your files"
