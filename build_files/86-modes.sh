#!/usr/bin/bash
# ==============================================================================
# STEP 86 — Edit Mode, Play Mode and Normal: one click each
# ==============================================================================
# WHAT THIS STEP IS FOR
#
# Royce, 2026-12-18: a one-click switch on the desktop between an "Edit Mode"
# and a gaming profile, changing the power profile, notifications and
# background sync. It is three icons in the app grid ("Edit Mode", "Play
# Mode", "Normal Mode") and `aq mode edit | play | normal | status`.
#
# ⚠️ WHY IT IS "PLAY MODE" AND NOT "GAME MODE". AquariusOS already has a Game
# Mode — Steam owning the whole screen (`aq game`, step 71). Two different
# things with one name would be a support call waiting to happen, so the
# desktop gaming profile is Play Mode, and the default is Normal.
#
# Everything arrived as plain files at step 50 (which copies system_files/):
#
#   /usr/libexec/aquarius-mode                      does all the work
#   /usr/share/aquarius/modes/{edit,play}.conf      the two presets
#   /usr/share/applications/aquarius-mode-*.desktop the three icons
#   /usr/lib/systemd/user/aquarius-mode-awake.service   holds "stay awake"
#   /usr/lib/systemd/user/aquarius-mode-login.service   tidies up after a
#                                                       restart, at every login
#   …service.d/50-aquarius-mode-hold.conf           makes our background jobs
#                                                   wait while a mode is on
#   the `aq mode` subcommand, inside /usr/bin/aq
#
# This step CHECKS all of it, reads the launchers back with
# desktop-file-validate, confirms the tools the modes drive are really in the
# image, and runs both mode tests against the copy IN the image.
#
# It installs nothing new except, if missing, desktop-file-utils for the check.
#
# Plain-English guide: docs/restart/modes.md
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

HELPER="/usr/libexec/aquarius-mode"
PRESETS="/usr/share/aquarius/modes"
APPS="/usr/share/applications"
USER_UNITS="/usr/lib/systemd/user"
ICONS="/usr/share/icons/Aquarius-Ice"

# ------------------------------------------------------------------------------
# 1. The program and its presets
# ------------------------------------------------------------------------------
say "The mode switcher and its two presets"
if [ -x "${HELPER}" ]; then
    ok "${HELPER} is present and runnable"
else
    bad "${HELPER} is missing or not runnable — every mode icon would do nothing"
fi
if python3 -c 'import py_compile, sys; py_compile.compile(sys.argv[1], cfile="/tmp/aq-mode.pyc", doraise=True)' "${HELPER}" 2> /tmp/aq-mode-py.txt; then
    ok "it is valid Python"
else
    bad "it has a syntax error:"
    sed 's/^/       /' /tmp/aq-mode-py.txt
fi
rm -f /tmp/aq-mode.pyc /tmp/aq-mode-py.txt

for mode in edit play; do
    f="${PRESETS}/${mode}.conf"
    aq_file_has "${f}" '^POWER_PROFILE=performance$' "${mode}: power profile Performance"
    aq_file_has "${f}" '^QUIET_NOTIFICATIONS=yes$' "${mode}: Do Not Disturb"
    aq_file_has "${f}" '^HOLD_BACKGROUND=yes$' "${mode}: background jobs wait"
    aq_file_has "${f}" '^PAUSE_APP_DOWNLOADS=yes$' "${mode}: GNOME Software downloads paused"
    aq_file_has "${f}" '^KEEP_AWAKE=(suspend|screen)$' "${mode}: stays awake"
done

# The rehearsal loads both presets the way a click would, and changes nothing.
if "${HELPER}" --dry-run > /tmp/aq-mode-dry.txt 2>&1; then
    ok "'aquarius-mode --dry-run' loads both presets"
    sed 's/^/       /' /tmp/aq-mode-dry.txt
else
    bad "'aquarius-mode --dry-run' failed:"
    sed 's/^/       /' /tmp/aq-mode-dry.txt
fi
aq_file_has /tmp/aq-mode-dry.txt 'Edit Mode: power=performance' "the rehearsal sees Edit Mode"
aq_file_has /tmp/aq-mode-dry.txt 'Play Mode: power=performance' "the rehearsal sees Play Mode"
aq_file_has /tmp/aq-mode-dry.txt 'gnome-session-inhibit' \
    "keep-awake will use GNOME's own inhibitor (the one GNOME's automatic suspend obeys)"
rm -f /tmp/aq-mode-dry.txt

# ------------------------------------------------------------------------------
# 2. `aq mode`
# ------------------------------------------------------------------------------
say "The aq mode command"
aq_file_has /usr/bin/aq '^    mode\)$' "aq dispatches 'mode'"
aq_file_has /usr/bin/aq 'aq mode edit' "aq's help text lists 'aq mode edit'"
aq_file_has /usr/bin/aq 'AQ_MODE_HELPER="/usr/libexec/aquarius-mode"' "aq mode calls ${HELPER}"

# ------------------------------------------------------------------------------
# 3. The tools a mode drives — all must already be in the image
# ------------------------------------------------------------------------------
say "What the modes switch, and the tools they switch it with"
aq_installed tuned-ppd
for tool in /usr/bin/systemd-inhibit /usr/bin/gnome-session-inhibit /usr/bin/gsettings \
    /usr/bin/dconf /usr/bin/notify-send /usr/bin/busctl; do
    if [ -x "${tool}" ]; then
        ok "${tool} is here"
    else
        bad "${tool} is missing — a mode would silently skip part of its job"
    fi
done
# powerprofilesctl is a nicety; without it the helper speaks to the power
# service on the system bus with busctl (checked just above).
if [ -x /usr/bin/powerprofilesctl ]; then
    ok "/usr/bin/powerprofilesctl is here"
else
    echo "  (for information) no powerprofilesctl — the helper will use busctl instead"
fi
# The two GNOME settings a mode flips must exist under exactly these names, or
# gsettings refuses and the change silently does not happen.
if aq_output_has 'show-banners' gsettings list-keys org.gnome.desktop.notifications; then
    ok "org.gnome.desktop.notifications show-banners exists (Do Not Disturb)"
else
    bad "org.gnome.desktop.notifications has no show-banners key — Do Not Disturb would not switch"
fi
if aq_output_has 'download-updates' gsettings list-keys org.gnome.software; then
    ok "org.gnome.software download-updates exists (GNOME Software's automatic downloads)"
else
    bad "org.gnome.software has no download-updates key — app downloads would not pause"
fi

# ------------------------------------------------------------------------------
# 4. The services and the "wait while a mode is on" drop-ins
# ------------------------------------------------------------------------------
say "Stay awake, tidy-up at login, and the background jobs that wait"
aq_file_has "${USER_UNITS}/aquarius-mode-awake.service" '^ExecStart=/usr/libexec/aquarius-mode keep-awake$' \
    "the keep-awake service runs the helper"
aq_file_has "${USER_UNITS}/aquarius-mode-awake.service" '^PartOf=graphical-session.target$' \
    "the keep-awake service ends with the login (it can never outlive it)"
aq_file_has "${USER_UNITS}/aquarius-mode-awake.service" '^ConditionPathExists=%t/aquarius/keep-awake$' \
    "the keep-awake service refuses to start unless a mode asked for it"
if [ -e "${USER_UNITS}/graphical-session.target.wants/aquarius-mode-awake.service" ]; then
    bad "aquarius-mode-awake.service is switched on at login — a mode must only ever be started by a click"
else
    ok "aquarius-mode-awake.service is NOT started at login (only a click starts it)"
fi

aq_file_has "${USER_UNITS}/aquarius-mode-login.service" '^ExecStart=/usr/libexec/aquarius-mode login$' \
    "the login tidy-up runs the helper"
aq_file_has "${USER_UNITS}/aquarius-mode-login.service" '^ConditionUser=!gdm-greeter$' \
    "the login tidy-up never runs for the login screen itself"
link="${USER_UNITS}/graphical-session.target.wants/aquarius-mode-login.service"
if [ -L "${link}" ] && [ -e "${link}" ]; then
    ok "the login tidy-up is switched on from /usr ($(readlink "${link}"))"
else
    bad "${link} is missing or dangling — a restart in Edit Mode would leave Do Not Disturb on"
fi

for unit in aquarius-brew-update aquarius-resolve-update-check; do
    aq_file_has "${USER_UNITS}/${unit}.service.d/50-aquarius-mode-hold.conf" \
        '^ConditionPathExists=!%t/aquarius/hold-background$' \
        "${unit} waits while a mode is on"
    [ -r "${USER_UNITS}/${unit}.service" ] || bad "${unit}.service itself is missing — the drop-in above is for nothing"
done
aq_file_has /usr/lib/systemd/system/bootc-fetch-apply-updates.service.d/50-aquarius-mode-hold.conf \
    '^ConditionPathExistsGlob=!/run/user/\*/aquarius/hold-background$' \
    "the automatic OS update (if switched on) waits while anybody has a mode on"
if aq_have systemctl; then
    echo "  (for information) bootc-fetch-apply-updates.timer: $(systemctl is-enabled bootc-fetch-apply-updates.timer 2> /dev/null || echo "not enabled / not present")"
fi

# ------------------------------------------------------------------------------
# 5. The three icons — read back, validated, with icons that really exist
# ------------------------------------------------------------------------------
say "The three app-grid icons"
if ! aq_have desktop-file-validate; then
    echo "desktop-file-validate is not here yet; installing desktop-file-utils."
    aq_dnf install desktop-file-utils
fi
for pair in "edit:Edit Mode:aquarius-editor" "play:Play Mode:aquarius-console" "normal:Normal Mode:aquarius-settings"; do
    mode="${pair%%:*}"
    rest="${pair#*:}"
    name="${rest%%:*}"
    icon="${rest#*:}"
    entry="${APPS}/aquarius-mode-${mode}.desktop"
    if [ ! -r "${entry}" ]; then
        bad "${entry} is missing"
        continue
    fi
    if desktop-file-validate "${entry}"; then
        ok "$(basename "${entry}") is a well-formed menu entry"
    else
        bad "$(basename "${entry}") is not a well-formed menu entry"
    fi
    aq_file_has "${entry}" "^Name=${name}\$" "  …called ${name}"
    aq_file_has "${entry}" "^Exec=${HELPER} ${mode} --notify\$" "  …runs 'aq mode ${mode}' and says what changed"
    aq_file_has "${entry}" '^Keywords=.*mode;' "  …and is found by searching"
    aq_file_has "${entry}" "^Icon=${icon}\$" "  …with the ${icon} icon"
    if [ -n "$(find "${ICONS}" -name "${icon}.svg" -o -name "${icon}.png" 2> /dev/null | head -n 1)" ]; then
        ok "  …which exists in the Aquarius-Ice theme"
    else
        bad "  …but ${icon} is not in ${ICONS} — the icon would be a blank square"
    fi
done
if [ -e "${APPS}/aquarius-game-mode.desktop" ] && grep -q '^Name=Play Mode' "${APPS}/aquarius-game-mode.desktop"; then
    bad "Game Mode's launcher is called Play Mode — the two names must stay apart"
fi

# ------------------------------------------------------------------------------
# 6. The tests, against the copy in the image
# ------------------------------------------------------------------------------
# test-modes.py: the save/put-back logic against a pretend computer.
# test-modes-cli.sh: the real program against fake gsettings/dconf/
# powerprofilesctl/systemctl, put first on PATH. Neither touches this image.
say "The mode tests, run against the copy in the image"
if python3 /ctx/tests/test-modes.py "${HELPER}"; then
    ok "test-modes.py: Normal puts everything back exactly"
else
    bad "test-modes.py failed — see above"
fi
if bash /ctx/tests/test-modes-cli.sh "${HELPER}"; then
    ok "test-modes-cli.sh: the real program drives the tools correctly"
else
    bad "test-modes-cli.sh failed — see above"
fi

aq_finish "Step 86 (Edit Mode / Play Mode)"
