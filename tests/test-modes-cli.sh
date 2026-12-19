#!/usr/bin/bash
# =============================================================================
# test-modes-cli.sh — the real `aquarius-mode` program, against fake tools
# =============================================================================
# PLAIN ENGLISH
#
# tests/test-modes.py checks the save-and-put-back LOGIC with a pretend
# computer written in Python. This checks the other half: that the program
# talks to the real tools correctly — reads `dconf`'s answers, `gsettings`,
# `powerprofilesctl get/list/set`, `systemctl --user` — by putting small fake
# versions of those tools first on the PATH. Each fake keeps its "setting" in a
# text file, so the test can look at what the program changed.
#
# Nothing on the computer running the test is touched.
#
#   Run it:  bash tests/test-modes-cli.sh
#            bash tests/test-modes-cli.sh /usr/libexec/aquarius-mode
# =============================================================================
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
TARGET="${1:-${HERE}/../system_files/usr/libexec/aquarius-mode}"
if [ -z "${1:-}" ]; then
    export AQ_MODES_DIR="${HERE}/../system_files/usr/share/aquarius/modes"
fi

T="$(mktemp -d)"
trap 'rm -rf "${T}"' EXIT
mkdir -p "${T}/bin" "${T}/db" "${T}/run"
export HOME="${T}/home" XDG_RUNTIME_DIR="${T}/run" XDG_STATE_HOME="${T}/state" \
    XDG_CONFIG_HOME="${T}/config" FAKE_DB="${T}/db"

FAILS=0
pass() { echo "  OK   $*"; }
fail() {
    echo "  FAIL $*"
    FAILS=$((FAILS + 1))
}
check() { # check "<what passed>" "<what failed>" <command...>
    local good="$1" badmsg="$2"
    shift 2
    if "$@"; then pass "${good}"; else fail "${badmsg}"; fi
}
expect() { # expect <file-in-db> <value> <what>
    local got
    got="$(cat "${FAKE_DB}/$1" 2> /dev/null || echo "<unset>")"
    if [ "${got}" = "$2" ]; then pass "$3"; else fail "$3 — got '${got}', wanted '$2'"; fi
}

# --- the fakes ---------------------------------------------------------------
# dconf: read/reset/write a key kept as a file named after its last part.
cat > "${T}/bin/dconf" << 'EOF'
#!/usr/bin/bash
k="$(basename "$2")"
case "$1" in
    read) cat "${FAKE_DB}/${k}" 2> /dev/null; exit 0 ;;
    reset) rm -f "${FAKE_DB}/${k}" ;;
esac
EOF
cat > "${T}/bin/gsettings" << 'EOF'
#!/usr/bin/bash
case "$1" in
    set) printf '%s' "$4" > "${FAKE_DB}/$3" ;;
    get) cat "${FAKE_DB}/$3" 2> /dev/null || echo true ;;
    list-keys) echo "show-banners download-updates other-key" ;;
    reset) rm -f "${FAKE_DB}/$3" ;;
esac
EOF
cat > "${T}/bin/powerprofilesctl" << 'EOF'
#!/usr/bin/bash
case "$1" in
    get) cat "${FAKE_DB}/power" ;;
    set) printf '%s' "$2" > "${FAKE_DB}/power" ;;
    list) printf '  performance:\n    Driver: x\n\n* balanced:\n    Driver: x\n\n  power-saver:\n    Driver: x\n' ;;
esac
EOF
cat > "${T}/bin/systemctl" << 'EOF'
#!/usr/bin/bash
echo "$*" >> "${FAKE_DB}/systemctl.log"
case "$2" in
    is-active) echo inactive; exit 3 ;;
    show) if [ "${*: -1}" = "aquarius-brew-update.service" ]; then
              printf 'ConditionResult=no\nConditionTimestamp=Thu 2026-12-18 10:00:00 UTC\n'
          else
              printf 'ConditionResult=yes\nConditionTimestamp=Thu 2026-12-18 10:00:00 UTC\n'
          fi ;;
esac
exit 0
EOF
cat > "${T}/bin/notify-send" << 'EOF'
#!/usr/bin/bash
# Record what Do Not Disturb was at the moment the notification was sent.
echo "$(cat "${FAKE_DB}/show-banners" 2> /dev/null || echo unset) | $*" >> "${FAKE_DB}/notify.log"
EOF
chmod +x "${T}"/bin/*
export PATH="${T}/bin:${PATH}"

# --- the starting point: balanced, DND never touched, downloads explicitly on
printf balanced > "${FAKE_DB}/power"
printf true > "${FAKE_DB}/download-updates"

echo "=== Edit Mode ==="
python3 "${TARGET}" edit --notify > "${T}/out.txt" || fail "aquarius-mode edit exited non-zero"
sed 's/^/       /' "${T}/out.txt"
expect power performance "power profile is performance"
expect show-banners false "Do Not Disturb is on"
expect download-updates false "GNOME Software downloads are paused"
check "hold flag exists" "no hold flag" test -e "${XDG_RUNTIME_DIR}/aquarius/hold-background"
check "keep-awake service started" "keep-awake service not started" \
    grep -q 'start aquarius-mode-awake.service' "${FAKE_DB}/systemctl.log"
check "the notification went out before Do Not Disturb" "notification sent after Do Not Disturb" \
    grep -q '^unset | ' "${FAKE_DB}/notify.log"

echo "=== status ==="
python3 "${TARGET}" status > "${T}/status.txt"
sed 's/^/       /' "${T}/status.txt"
check "status says Edit Mode" "status wrong" grep -q "Edit Mode is ON" "${T}/status.txt"

echo "=== Normal ==="
python3 "${TARGET}" normal > "${T}/out.txt" || fail "aquarius-mode normal exited non-zero"
sed 's/^/       /' "${T}/out.txt"
expect power balanced "power profile back to balanced"
expect show-banners "<unset>" "Do Not Disturb RESET (it had never been set)"
expect download-updates true "GNOME Software downloads back on"
check "hold flag gone" "hold flag left behind" test ! -e "${XDG_RUNTIME_DIR}/aquarius/hold-background"
check "the skipped Homebrew job was started once" "skipped job not restarted" \
    grep -q 'start --no-block aquarius-brew-update.service' "${FAKE_DB}/systemctl.log"
check "keep-awake service stopped" "keep-awake not stopped" \
    grep -q 'stop aquarius-mode-awake.service' "${FAKE_DB}/systemctl.log"

echo "=== unknown mode ==="
if python3 "${TARGET}" turbo > /dev/null 2>&1; then fail "an unknown mode was accepted"; else pass "an unknown mode is refused"; fi

if [ "${FAILS}" -ne 0 ]; then
    echo "test-modes-cli: ${FAILS} check(s) failed"
    exit 1
fi
echo "test-modes-cli: all checks passed"
