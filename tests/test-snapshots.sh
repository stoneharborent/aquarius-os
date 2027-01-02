#!/usr/bin/env bash
# shellcheck disable=SC2015,SC2034  # pass/fail one-liners; variables are read by the sourced helper
# ==============================================================================
# Tests for the snapshot helper (aq snapshot …)
# ==============================================================================
# WHAT THESE TESTS PROTECT
#
# /usr/libexec/aquarius-snapshots makes three promises that matter more than
# anything else it does:
#
#   1. Restoring NEVER overwrites. A file comes back BESIDE the original, as
#      "<name> (restored from YYYY-MM-DD HH.MM).<ext>".
#   2. Without --from, restore picks the newest snapshot whose copy is
#      DIFFERENT from the file as it is now — so a file you saved over comes
#      back as it was before the bad save, not as an identical copy of it.
#   3. The boot-time setup never touches a home folder it cannot snapshot
#      (no conversion, no moving), and never re-creates a config that exists.
#
# None of that needs a real btrfs disk to test. The helper reads everything
# about snapper through one variable (AQS_SNAPPER), so this points it at a fake
# snapper that answers from a pretend folder tree:
#
#     <tmp>/home/.snapshots/3/snapshot/royce/…    an older snapshot
#     <tmp>/home/.snapshots/5/snapshot/royce/…    a newer one
#
# Nothing here needs root and nothing touches the machine it runs on.
#
# HOW TO RUN IT
#   ./tests/test-snapshots.sh
#   ./tests/test-snapshots.sh /usr/libexec/aquarius-snapshots   (installed copy)
# ==============================================================================

set -u

HERE="$(cd "$(dirname "$0")" && pwd)"
HELPER="${1:-${HERE}/../system_files/usr/libexec/aquarius-snapshots}"
if [ ! -r "${HELPER}" ]; then
    echo "test-snapshots: cannot read ${HELPER}" >&2
    exit 1
fi
export LC_ALL=C

PASSED=0
FAILED=0
pass() {
    echo "  ok   $*"
    PASSED=$((PASSED + 1))
}
fail() {
    echo "  FAIL $*"
    FAILED=$((FAILED + 1))
}
same() { # same <got> <want> <what>
    if [ "$1" = "$2" ]; then
        pass "$3"
    else
        fail "$3 — got '$1', wanted '$2'"
    fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

# ------------------------------------------------------------------------------
# The fake snapper
# ------------------------------------------------------------------------------
mkdir -p "${TMP}/bin"
cat > "${TMP}/bin/snapper" << 'FAKE'
#!/usr/bin/env bash
# Answers the handful of questions aquarius-snapshots asks, from FAKE_SUB.
echo "$*" >> "${FAKE_LOG}"
args=" $* "
case "${args}" in
    *" list-configs "*)
        [ -n "${FAKE_NOCONFIG:-}" ] || echo "home,${FAKE_SUB}"
        ;;
    *" get-config "*)
        echo "TIMELINE_CREATE,${FAKE_TIMELINE:-yes}"
        ;;
    *" list "*)
        echo '0,,current'
        echo '3,2026-12-18 10:00:01,timeline'
        echo '5,2026-12-18 11:00:02,"hourly, with a comma"'
        ;;
    *" create-config "* | *" set-config "*) ;;
    *" create "*) echo 7 ;;
esac
FAKE
chmod +x "${TMP}/bin/snapper"

# Load the helper's functions without running it.
# shellcheck source=/dev/null
source "${HELPER}"
set +e +u
set -u

export AQS_SNAPPER="${TMP}/bin/snapper"
export FAKE_LOG="${TMP}/snapper.log"
export FAKE_SUB="${TMP}/home"
AQS_HOME_SUBVOL="${TMP}/home"
AQS_STATE_DIR="${TMP}/state"
AQS_STATE_FILE="${AQS_STATE_DIR}/home.state"
: > "${FAKE_LOG}"

# ------------------------------------------------------------------------------
echo "== Can this folder be snapshotted? (the decision, from its two facts)"
same "$(aqs_classify btrfs 256 1)" subvolume "btrfs + inode 256 is the top of a subvolume"
same "$(aqs_classify btrfs 4711 1)" btrfs-folder "btrfs + any other inode is an ordinary folder"
same "$(aqs_classify ext2/ext3 2 1)" not-btrfs "ext4 cannot be snapshotted"
same "$(aqs_classify exfat 1 1)" not-btrfs "exFAT cannot be snapshotted"
same "$(aqs_classify fuseblk 256 1)" not-btrfs "NTFS (fuseblk) with an unlucky inode 256 is still not btrfs"
same "$(aqs_classify btrfs 256 0)" missing "something that is not a folder"
same "$(aqs_classify_path "${TMP}/nope")" missing "a folder that does not exist"
k="$(aqs_classify_path "${TMP}")"
if [ "${k}" != subvolume ] && [ "${k}" != missing ]; then
    pass "an ordinary temp folder is never called a subvolume (${k})"
else
    fail "an ordinary temp folder classified as ${k}"
fi

echo "== Folders that must never get a config of their own"
for p in / /usr /usr/lib /etc /var /var/lib/flatpak /sysroot /boot "${TMP}/home" /home /x/.snapshots/3; do
    if aqs_refused "${p}" > /dev/null; then pass "refuses ${p}"; else fail "would accept ${p}"; fi
done
for p in /var/home/royce/Projects /run/media/royce/Footage /mnt/work; do
    if aqs_refused "${p}" > /dev/null; then fail "refuses ${p}"; else pass "accepts ${p}"; fi
done

echo "== Config names"
same "$(aqs_config_name "${TMP}/home")" home "the home folder is 'home'"
same "$(aqs_config_name /var/home/royce/Projects)" folder-projects "a folder in your home"
same "$(aqs_config_name "/home/royce/My Projects")" folder-my-projects "spaces become dashes"
same "$(aqs_config_name "/run/media/royce/Footage SSD")" drive-footage-ssd "an outside drive"
same "$(aqs_config_name "/run/media/royce/Footage SSD/Job 12")" drive-footage-ssd-job-12 "a folder on an outside drive"
same "$(aqs_config_name /mnt/work)" folder-mnt-work "anywhere else"
same "$(aqs_config_name "/var/home/royce/Café ★")" folder-caf "non-ASCII is dropped, not passed to snapper"
same "$(aqs_config_name "/var/home/royce/!!!")" folder-unnamed "a name with nothing usable in it"
long="$(aqs_config_name "/var/home/royce/$(printf 'a%.0s' {1..80})")"
if [ "${#long}" -le 48 ]; then pass "long names are cut to 48 characters"; else fail "name is ${#long} long"; fi
for p in /var/home/royce/root /var/home/royce/home; do
    n="$(aqs_config_name "${p}")"
    if [ "${n}" != root ] && [ "${n}" != home ]; then pass "${p} is not named '${n#folder-}' bare (${n})"; else fail "${p} named ${n}"; fi
done

echo "== Restored file names"
S="2026-12-18 14.00"
same "$(aqs_restored_name report.docx "${S}" 0)" "report (restored from ${S}).docx" "the extension stays at the end"
same "$(aqs_restored_name clip.tar.gz "${S}" 0)" "clip (restored from ${S}).tar.gz" ".tar.gz stays whole"
same "$(aqs_restored_name .bashrc "${S}" 0)" ".bashrc (restored from ${S})" "a hidden file"
same "$(aqs_restored_name .config.json "${S}" 0)" ".config (restored from ${S}).json" "a hidden file with an extension"
same "$(aqs_restored_name Notes "${S}" 0)" "Notes (restored from ${S})" "no extension"
same "$(aqs_restored_name Shoot.2026 "${S}" 1)" "Shoot.2026 (restored from ${S})" "a folder's name is never split"
same "$(aqs_restored_name "Cut 2026.12.18 final" "${S}" 0)" "Cut 2026.12.18 final (restored from ${S})" "a dot followed by words is not an extension"
same "$(aqs_restored_name report.docx "${S}" 0 2)" "report (restored from ${S} 2).docx" "the second copy gets a 2"
same "$(aqs_stamp "2026-12-18 14:00:59")" "${S}" "snapper's time becomes a file-name-safe stamp"

echo "== Paths"
same "$(aqs_rel_path /var/home /var/home/royce/a.txt)" royce/a.txt "path inside the subvolume"
same "$(aqs_rel_path /var/home /var/home)" "" "the subvolume itself"
if aqs_rel_path /var/home /var/homework/x > /dev/null; then fail "/var/homework is inside /var/home"; else pass "/var/homework is not inside /var/home"; fi
same "$(aqs_abspath /home/royce/gone.txt)" /var/home/royce/gone.txt "/home is the real /var/home"
same "$(cd "${TMP}" && aqs_abspath ./x.txt)" "$(cd "${TMP}" && pwd -P)/x.txt" "a relative path is made absolute"

# ------------------------------------------------------------------------------
# A pretend home folder with two snapshots
# ------------------------------------------------------------------------------
H="${TMP}/home"
mkdir -p "${H}/royce/Docs" "${H}/.snapshots/3/snapshot/royce/Docs" "${H}/.snapshots/5/snapshot/royce/Docs"
echo "version one" > "${H}/.snapshots/3/snapshot/royce/Docs/script.txt"
echo "version two" > "${H}/.snapshots/5/snapshot/royce/Docs/script.txt"
echo "only old" > "${H}/.snapshots/3/snapshot/royce/Docs/old.txt"
mkdir -p "${H}/.snapshots/5/snapshot/royce/Docs/Folder"
echo inside > "${H}/.snapshots/5/snapshot/royce/Docs/Folder/f.txt"

echo "== Reading snapper's answers"
same "$(aqs_configs)" "home	${H}" "configs are read from snapper's CSV"
same "$(aqs_config_for "${H}/royce/Docs/x")" "home	${H}" "a file is matched to the config that holds it"
same "$(aqs_snapshots home | wc -l | tr -d ' ')" 2 "snapshot 0 ('current') is not a snapshot"
same "$(aqs_snapshots home | tail -n 1 | cut -f3)" "hourly, with a comma" "a note with a comma in it survives"

echo "== Restore: a deleted file"
out="$(aqs_restore "${H}/royce/Docs/script.txt")"
want="${H}/royce/Docs/script (restored from 2026-12-18 11.00).txt"
if [ -f "${want}" ] && [ "$(cat "${want}")" = "version two" ]; then
    pass "the newest snapshot's copy comes back, beside where it was"
else
    fail "deleted file not restored as expected: ${out}"
fi

echo "== Restore: a file that was saved over"
echo "version two" > "${H}/royce/Docs/script.txt"
aqs_restore "${H}/royce/Docs/script.txt" > /dev/null
want="${H}/royce/Docs/script (restored from 2026-12-18 10.00).txt"
if [ -f "${want}" ] && [ "$(cat "${want}")" = "version one" ]; then
    pass "a snapshot identical to the current file is skipped; the one before it comes back"
else
    fail "saved-over file restored the wrong version"
fi
same "$(cat "${H}/royce/Docs/script.txt")" "version two" "the current file is never touched"

echo "== Restore: never overwrite"
aqs_restore "${H}/royce/Docs/script.txt" --from 5 > /dev/null
aqs_restore "${H}/royce/Docs/script.txt" --from 5 > /dev/null
if [ -f "${H}/royce/Docs/script (restored from 2026-12-18 11.00 2).txt" ]; then
    pass "a second restore of the same version gets ' 2', the first copy is kept"
else
    fail "second restore did not get a new name"
fi
same "$(cat "${H}/royce/Docs/script (restored from 2026-12-18 11.00).txt")" "version two" "the first restored copy is unchanged"

echo "== Restore: --from, folders, and refusals"
aqs_restore "${H}/royce/Docs/old.txt" --from 3 > /dev/null
[ -f "${H}/royce/Docs/old (restored from 2026-12-18 10.00).txt" ] && pass "--from picks that snapshot" || fail "--from 3 did not restore"
aqs_restore "${H}/royce/Docs/Folder" > /dev/null
[ -f "${H}/royce/Docs/Folder (restored from 2026-12-18 11.00)/f.txt" ] && pass "a whole folder comes back" || fail "folder restore"
if aqs_restore "${H}/royce/Docs/old.txt" --from 5 > /dev/null 2>&1; then fail "restored a file from a snapshot that does not have it"; else pass "refuses a snapshot that does not have the file"; fi
if aqs_restore "${H}/royce/Docs/old.txt" --from 9 > /dev/null 2>&1; then fail "restored from a snapshot that does not exist"; else pass "refuses a snapshot number that does not exist"; fi
if aqs_restore "${H}/royce/Docs/old.txt" --from abc > /dev/null 2>&1; then fail "accepted --from abc"; else pass "refuses --from that is not a number"; fi
if aqs_restore "${H}/royce/Gone/x.txt" > /dev/null 2>&1; then fail "restored into a missing folder"; else pass "asks for the folder first when the folder is gone too"; fi
if aqs_restore "${TMP}/elsewhere.txt" > /dev/null 2>&1; then fail "restored a file outside any snapshotted folder"; else pass "refuses a file outside the snapshotted folders"; fi

echo "== Status"
mkdir -p "${TMP}/me/.steam/root/steamapps/common" "${TMP}/me/Miracle Drive"
same "$(HOME="${TMP}/me" aqs_status | grep -c "Steam's games are left out")" 0 "games in an ordinary folder: nothing special"
same "$(aqs_classify_path() { echo subvolume; }; HOME="${TMP}/me" aqs_status | grep -c "Steam's games are left out")" 1 "games in a subvolume of their own: it says they are left out"
same "$(HOME="${TMP}/me" aqs_status | grep -c "Miracle Drive")" 0 "Miracle Drive in an ordinary folder: nothing special"
same "$(aqs_classify_path() { echo subvolume; }; HOME="${TMP}/me" aqs_status | grep -c "Your Miracle Drive is left out")" 1 "Miracle Drive in a subvolume of its own: it says so, too"

echo "== Boot-time setup"
export AQS_TEST_AS_ROOT=1
mkdir -p "${TMP}/plain"
: > "${FAKE_LOG}"
FAKE_NOCONFIG=1 AQS_HOME_SUBVOL="${TMP}/plain" aqs_boot_setup > /dev/null 2>&1
state="$(sed -n 's/^STATE=//p' "${AQS_STATE_FILE}")"
if [ "${state}" = not-btrfs ] || [ "${state}" = not-subvolume ]; then
    pass "a home folder that cannot be snapshotted is written down as '${state}'"
else
    fail "state was '${state}'"
fi
if grep -q create-config "${FAKE_LOG}"; then fail "it tried to set up a folder it cannot snapshot"; else pass "and nothing was set up or changed"; fi
[ -d "${TMP}/plain" ] && [ ! -e "${TMP}/plain/.snapshots" ] && pass "the folder itself is untouched" || fail "the folder was changed"

: > "${FAKE_LOG}"
aqs_classify_path() { echo subvolume; }
FAKE_NOCONFIG=1 AQS_HOME_SUBVOL="${TMP}/plain" aqs_boot_setup > /dev/null 2>&1
if grep -q -- "-c home create-config ${TMP}/plain" "${FAKE_LOG}" && grep -q "set-config.*TIMELINE_CREATE=yes.*ALLOW_GROUPS=wheel.*SYNC_ACL=yes" "${FAKE_LOG}"; then
    pass "a subvolume with no config gets config 'home' with the retention settings"
else
    fail "subvolume was not set up as expected:"; sed 's/^/        /' "${FAKE_LOG}"
fi
same "$(sed -n 's/^STATE=//p' "${AQS_STATE_FILE}")" on "and the state says on"

: > "${FAKE_LOG}"
FAKE_TIMELINE=no aqs_boot_setup > /dev/null 2>&1
if grep -q -e create-config -e set-config "${FAKE_LOG}"; then fail "an existing config was changed at boot"; else pass "an existing config is left exactly as it is"; fi
same "$(sed -n 's/^STATE=//p' "${AQS_STATE_FILE}")" off "'aq snapshot off' survives a reboot"

mkdir -p "${TMP}/withdir/.snapshots"
if why="$(aqs_create home "${TMP}/withdir")"; then fail "set up over an existing .snapshots folder"; else pass "refuses to set up over an existing .snapshots folder"; fi

echo
echo "${PASSED} passed, ${FAILED} failed"
[ "${FAILED}" -eq 0 ]
