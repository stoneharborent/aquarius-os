#!/usr/bin/env bash
# ==============================================================================
# Tests for the five GNOME 51 defaults (2026-12-18)
# ==============================================================================
# WHAT THIS CHECKS, IN PLAIN ENGLISH
#
# The real proof happens inside the finished image: build_files/50 and 78 look
# every setting up in Fedora's own GNOME and read the values back. This test is
# the fast half that runs anywhere, in seconds, without Fedora:
#
#   1. The two override files are well-formed and LAYER the right way: every
#      image gets reduced-motion 'no-preference'; the handheld's "91" file wins
#      with 'reduce' and adds orientation-lock=false. Checked by compiling them
#      with --strict against small stand-in schemas that declare the same
#      settings with the same types, then asking gsettings for the values.
#      (Stand-ins, because GNOME 51's real schemas are not on a CI runner. They
#      prove the files' shape and their order, not that GNOME has the keys —
#      that is what the build steps prove.)
#   2. Bazaar is on Flatpak's shopping list AND in our catalogue, ticked, with
#      the same id in both.
#   3. /etc/xdg/mimeapps.list sends PDFs to Papers, once each.
#   4. The handheld file is named so that it sorts after the every-image one.
#
# Run:  ./tests/test-gnome51-defaults.sh
# ==============================================================================

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCHEMAS_SRC="${ROOT}/system_files/usr/share/glib-2.0/schemas"
EVERY="${SCHEMAS_SRC}/zz1-aquarius-50-gnome51.gschema.override"
HANDHELD="${ROOT}/handheld_files/usr/share/glib-2.0/schemas/zz1-aquarius-91-gnome51-handheld.gschema.override"
PREINSTALL="${ROOT}/system_files/usr/share/flatpak/preinstall.d/aquarius-creator-apps.preinstall"
CATALOG="${ROOT}/system_files/usr/share/aquarius/apps/catalog.ini"
MIMEAPPS="${ROOT}/system_files/etc/xdg/mimeapps.list"

fails=0
ok() { echo "  OK   $*"; }
bad() {
    echo "  FAIL $*"
    fails=$((fails + 1))
}

for tool in glib-compile-schemas gsettings; do
    if ! command -v "${tool}" > /dev/null 2>&1; then
        echo "this test needs ${tool} (the glib2 / libglib2.0-bin package)" >&2
        exit 2
    fi
done

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT

# ------------------------------------------------------------------------------
# Stand-in schemas: the same schema ids, key names and types GNOME uses.
# ------------------------------------------------------------------------------
write_stand_ins() { # write_stand_ins <dir>
    cat > "$1/aq-test.gschema.xml" << 'XML'
<?xml version="1.0" encoding="UTF-8"?>
<schemalist>
  <enum id="aq.test.SendEvents">
    <value nick="enabled" value="0"/>
    <value nick="disabled" value="1"/>
    <value nick="disabled-on-external-mouse" value="2"/>
  </enum>
  <enum id="aq.test.ReducedMotion">
    <value nick="no-preference" value="0"/>
    <value nick="reduce" value="1"/>
  </enum>
  <schema id="org.gnome.desktop.peripherals.touchpad" path="/org/gnome/desktop/peripherals/touchpad/">
    <key name="send-events" enum="aq.test.SendEvents"><default>'enabled'</default></key>
  </schema>
  <schema id="org.gnome.desktop.a11y.interface" path="/org/gnome/desktop/a11y/interface/">
    <key name="reduced-motion" enum="aq.test.ReducedMotion"><default>'no-preference'</default></key>
  </schema>
  <schema id="org.gnome.desktop.interface" path="/org/gnome/desktop/interface/">
    <key name="enable-animations" type="b"><default>false</default></key>
  </schema>
  <schema id="org.gnome.settings-daemon.peripherals.touchscreen" path="/org/gnome/settings-daemon/peripherals/touchscreen/">
    <key name="orientation-lock" type="b"><default>true</default></key>
  </schema>
</schemalist>
XML
}

get() { # get <dir> <schema> <key>
    GSETTINGS_BACKEND=memory GSETTINGS_SCHEMA_DIR="$1" gsettings get "$2" "$3" 2> /dev/null || echo '<error>'
}
want() { # want <dir> <label> <schema> <key> <expected>
    local got
    got="$(get "$1" "$3" "$4")"
    if [ "${got}" = "$5" ]; then
        ok "$2: $3 $4 = ${got}"
    else
        bad "$2: $3 $4 is ${got}, expected $5"
    fi
}

echo "== 1. the override files compile with --strict and layer correctly =="
DESK="${WORK}/desktop"
HH="${WORK}/handheld"
mkdir -p "${DESK}" "${HH}"
write_stand_ins "${DESK}"
write_stand_ins "${HH}"
cp "${EVERY}" "${DESK}/"
cp "${EVERY}" "${HANDHELD}" "${HH}/"
for d in "${DESK}" "${HH}"; do
    if glib-compile-schemas --strict "${d}" 2> "${WORK}/err.txt"; then
        ok "$(basename "${d}") files compile with --strict"
    else
        sed 's/^/       /' "${WORK}/err.txt"
        bad "$(basename "${d}") files do not compile with --strict"
    fi
done
want "${DESK}" desktop org.gnome.desktop.peripherals.touchpad send-events "'disabled-on-external-mouse'"
want "${DESK}" desktop org.gnome.desktop.a11y.interface reduced-motion "'no-preference'"
want "${DESK}" desktop org.gnome.desktop.interface enable-animations "true"
want "${DESK}" desktop org.gnome.settings-daemon.peripherals.touchscreen orientation-lock "true"
want "${HH}" handheld org.gnome.desktop.peripherals.touchpad send-events "'disabled-on-external-mouse'"
want "${HH}" handheld org.gnome.desktop.a11y.interface reduced-motion "'reduce'"
want "${HH}" handheld org.gnome.desktop.interface enable-animations "true"
want "${HH}" handheld org.gnome.settings-daemon.peripherals.touchscreen orientation-lock "false"

echo "== 2. Bazaar is offered, the same way in both files =="
BAZ=io.github.kolunmi.Bazaar
if grep -qx "\[Flatpak Preinstall ${BAZ}\]" "${PREINSTALL}"; then
    ok "${BAZ} is on Flatpak's shopping list"
else
    bad "${BAZ} is not on ${PREINSTALL}"
fi
BAZ_BLOCK="$(awk -v id="[${BAZ}]" '$0==id{on=1;next} /^\[/{on=0} on' "${CATALOG}")"
if [ -n "${BAZ_BLOCK}" ]; then
    ok "${BAZ} has a catalogue entry"
else
    bad "${BAZ} has no entry in ${CATALOG}"
fi
for line in 'Name=Bazaar' 'Category=Utilities' 'Recommended=true'; do
    if grep -qx "${line}" <<< "${BAZ_BLOCK}"; then
        ok "catalogue: ${line}"
    else
        bad "catalogue entry for ${BAZ} lacks ${line}"
    fi
done
if grep -q 'kolunmi.Bazaar' "${SCHEMAS_SRC}"/zz1-aquarius-20-shell.gschema.override; then
    bad "Bazaar is pinned to the dock — a Flatpak's entry does not exist at build time"
else
    ok "Bazaar is not pinned to the dock"
fi

echo "== 3. PDFs open in Papers =="
for t in application/pdf application/x-pdf; do
    n="$(grep -c "^${t}=" "${MIMEAPPS}" || true)"
    if [ "${n}" = "1" ] && grep -qx "${t}=org.gnome.Papers.desktop" "${MIMEAPPS}"; then
        ok "${t} -> org.gnome.Papers.desktop (once)"
    else
        bad "${t} is listed ${n} time(s) in mimeapps.list, or not as org.gnome.Papers.desktop"
    fi
done

echo "== 4. the handheld file sorts after the every-image file =="
last="$(printf '%s\n' "$(basename "${EVERY}")" "$(basename "${HANDHELD}")" | LC_ALL=C sort | tail -1)"
if [ "${last}" = "$(basename "${HANDHELD}")" ]; then
    ok "$(basename "${HANDHELD}") sorts last, so its answers win"
else
    bad "$(basename "${HANDHELD}") sorts BEFORE $(basename "${EVERY}") — the handheld's answers would lose"
fi

echo
if [ "${fails}" -eq 0 ]; then
    echo "All GNOME 51 default checks passed."
else
    echo "${fails} check(s) failed."
    exit 1
fi
