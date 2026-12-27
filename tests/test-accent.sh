#!/usr/bin/bash
# =============================================================================
# test-accent.sh — the accent color reaches the startup, login and shutdown
# =============================================================================
# WHAT THIS PROVES
#
# Runs the real programs in a pretend computer (a temporary folder with only the
# files they touch), and checks:
#
#   1. The shades for the standard teal are the ones the mark is drawn in.
#   2. With no color chosen, nothing is repainted.
#   3. A chosen color gives a complete second theme in /run that points at
#      itself, with frames in the new color and the old teal gone from them.
#   4. Going back to teal removes it again.
#   5. Nonsense from the kernel options or from a person is refused, and never
#      stops the start.
#   6. A broken picture means the standard teal, not half a theme.
#   7. The start menu is told, and forgets again, also when /boot is read-only.
#
# HOW TO RUN IT
#   ./tests/test-accent.sh       (the repo's copy; needs gcc, libpng, python3-pil)
#   ./tests/test-accent.sh /     (inside a finished image)
#
# Not covered: whether GRUB, systemd and Plymouth do their part. That is what
# tests/rehearse-mac-convert.sh does, in a virtual computer that really starts.
# =============================================================================
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${1:-}"
W="$(mktemp -d)"
trap 'rm -rf "${W}"' EXIT
FAILS=0
t() { # t <what> <command...>
    if "${@:2}" > "${W}/out" 2>&1; then echo "  OK   $1"; else
        echo "  FAIL $1"
        sed 's/^/         /' "${W}/out"
        FAILS=$((FAILS + 1))
    fi
}

R="${W}/pc"
mkdir -p "${R}"/{etc,run,proc,boot/grub2,usr/libexec,usr/share/plymouth/themes,usr/share/miracleos}
if [ -n "${SRC}" ]; then FILES="${SRC%/}"; else
    FILES="${HERE}/system_files"
    gcc -O2 -Wall -Wextra -o "${W}/accent-paint" "${HERE}/build_files/accent-paint.c" -lpng -lm || exit 1
fi
cp "${W}/accent-paint" "${R}/usr/libexec/" 2> /dev/null || cp "${FILES}/usr/libexec/accent-paint" "${R}/usr/libexec/"
cp "${FILES}"/usr/libexec/miracleos-accent-{theme,root} "${R}/usr/libexec/"
cp -R "${FILES}/usr/share/plymouth/themes/aquarius" "${R}/usr/share/plymouth/themes/"
cp -R "${FILES}/usr/share/miracleos/accent" "${R}/usr/share/miracleos/"
export MIRACLEOS_ACCENT_ROOT="${R}"
PAINT="${R}/usr/libexec/accent-paint"
THEME="${R}/usr/libexec/miracleos-accent-theme"
MAIN="${R}/usr/libexec/miracleos-accent-root"
STD="${R}/usr/share/plymouth/themes/aquarius"
RUN="${R}/run/plymouth/themes/aquarius"
boot() { echo "quiet splash $* root=x" > "${R}/proc/cmdline" && "${THEME}" --boot; }
no_theme() { [ ! -e "${RUN}" ] && [ -z "$(ls -A "${R}/run/plymouth/themes" 2> /dev/null)" ]; }

echo "== The shades"
shades() { [ "$("${PAINT}" --shades 19B5A5 $1 | tr '\n' ' ')" = "$2 " ]; }
t "standard teal, dark" shades "" "#69D9CA #04897C"
t "standard teal, light" shades light "#019B8D #066960"
for pair in "Aquarius-Midnight " "hicolor light"; do
    svg="${FILES}/usr/share/icons/${pair%% *}/scalable/apps/aquarius-logo.svg"
    # shellcheck disable=SC2086
    for shade in $("${PAINT}" --shades 19B5A5 ${pair#* }); do t "${pair%% *}: the mark is drawn in ${shade}" grep -qi "${shade}" "${svg}"; done
done

echo "== At the start"
boot
t "no color chosen: nothing is repainted" no_theme
boot miracleos.accent=19B5A5
t "the standard teal: nothing is repainted" no_theme
for bad in "miracleos.accent=" "miracleos.accent=red" "miracleos.accent=F4743B00" 'miracleos.accent=$(reboot)' 'miracleos.accent=../../e'; do
    # shellcheck disable=SC2086
    t "refused, and the start goes on: ${bad}" boot ${bad}
    t "  and nothing is repainted" no_theme
done

T0="$(date +%s%N)"
boot miracleos.accent=F4743B
echo "       (it took $((($(date +%s%N) - T0) / 1000000)) ms)"
same_files() { diff <(cd "${STD}" && ls) <(cd "${RUN}" && ls); }
t "an orange: there is a complete second theme" same_files
t "  it plays its own pictures" grep -qx 'ImageDir=/run/plymouth/themes/aquarius' "${RUN}/aquarius.plymouth"
t "  and its own script" grep -qx 'ScriptFile=/run/plymouth/themes/aquarius/aquarius.script' "${RUN}/aquarius.plymouth"
t "  the last frame has changed" sh -c "! cmp -s '${STD}/hold.png' '${RUN}/hold.png'"
t "  the hold is still the last frame" cmp "${RUN}/hold.png" "${RUN}/$(cd "${STD}" && printf '%s\n' boot-*.png | tail -n 1)"
t "  the password box has not changed" cmp "${STD}/box.png" "${RUN}/box.png"
t "  the system's own pictures are untouched" diff -r "${STD}" "${FILES}/usr/share/plymouth/themes/aquarius"

if python3 -c 'import PIL' 2> /dev/null; then
    t "  every frame: teal gone, orange in its place, same outline" python3 - "${STD}" "${RUN}" "${R}/usr/share/miracleos/accent/plymouth" << 'PY'
import colorsys
import pathlib
import sys

from PIL import Image

old, new, maps = map(pathlib.Path, sys.argv[1:])


def hues(path):
    teal = orange = 0
    for count, (r, g, b, a) in Image.open(path).convert("RGBA").getcolors(1 << 24):
        if a < 200:
            continue
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        # The upper orange is a pale one, hence the lower limit for it.
        teal += count * (s > 0.45 and v > 0.3 and 0.44 < h < 0.52)
        orange += count * (s > 0.25 and v > 0.3 and h < 0.09)
    return teal, orange


bad = 0
for path in sorted(old.glob("*.png")):
    was, now = hues(path), hues(new / path.name)
    if Image.open(path).convert("RGBA").getchannel("A").tobytes() != Image.open(new / path.name).convert("RGBA").getchannel("A").tobytes():
        bad += 1
        print(path.name, "has another outline")
    if was[0] > 20 and not (maps / path.name).exists():
        bad += 1
        print(path.name, "has teal but no map: run branding/render-accent-maps.sh")
    if now[0] > max(10, was[0] * 0.02) or (was[0] > 50 and now[1] < was[0] * 0.7):
        bad += 1
        print(path.name, "teal/orange before", was, "after", now)
sys.exit(bad > 0)
PY
fi

boot
t "back to no color: the second theme is gone" no_theme
mv "${STD}/hold.png" "${W}/hold.png"
echo "not a picture" > "${STD}/hold.png"
t "a broken picture does not stop the start" boot miracleos.accent=F4743B
t "  and leaves no half theme" no_theme
mv "${W}/hold.png" "${STD}/hold.png"

echo "== Choosing a color"
if ! command -v grub2-editenv > /dev/null; then
    # Ubuntu's name for the same program.
    if ! EDITENV="$(command -v grub-editenv)"; then
        echo "  FAIL grub-editenv is not installed here (package grub-common), so this part can't be tested"
        exit 1
    fi
    mkdir "${W}/bin" && ln -s "${EDITENV}" "${W}/bin/grub2-editenv"
    sed -i "s#^PATH=.*#PATH=/usr/bin:/usr/sbin:${W}/bin#" "${MAIN}"
fi
ENVFILE="${R}/boot/grub2/grubenv"
t "set '#f4743b'" "${MAIN}" set '#f4743b'
t "  is written down" grep -qx '#F4743B' "${R}/etc/miracleos/accent"
t "  the start menu knows it" grep -qx 'miracle_accent=miracleos.accent=F4743B' "${ENVFILE}"
t "  its notes still have the size GRUB insists on" sh -c "[ \"\$(stat -c %s '${ENVFILE}')\" = 1024 ]"
t "  the shutdown animation is repainted" test -s "${RUN}/shutdown-0001.png"
t "nonsense is refused" sh -c "! '${MAIN}' set 'red; reboot'"
t "  and changes nothing" grep -qx '#F4743B' "${R}/etc/miracleos/accent"
t "the standard teal" "${MAIN}" set 19B5A5
t "  the start menu forgets the color" sh -c "! grep -q miracle_accent '${ENVFILE}'"
t "  no second theme" no_theme
"${MAIN}" set 4B8DF8 > /dev/null 2>&1
t "reset" "${MAIN}" reset
t "  nothing is left" sh -c "[ ! -e '${R}/etc/miracleos/accent' ] && ! grep -q miracle_accent '${ENVFILE}'"

# On a running system /boot can be read-only. Needs an administrator who may
# mount, so inside an image build this part says that it did not run.
ADMIN=()
[ "$(id -u)" = 0 ] || ADMIN=(sudo -n)
if "${ADMIN[@]}" mount -t tmpfs -o mode=755 none "${R}/boot" 2> /dev/null; then
    trap '"${ADMIN[@]}" umount "${R}/boot"; "${ADMIN[@]}" rm -rf "${W}"' EXIT
    "${ADMIN[@]}" mkdir "${R}/boot/grub2"
    "${ADMIN[@]}" mount -o remount,ro "${R}/boot"
    as_admin() { "${ADMIN[@]}" env "MIRACLEOS_ACCENT_ROOT=${R}" "${MAIN}" "$@"; }
    t "a read-only /boot: set" as_admin set F4743B
    t "  the start menu knows it" grep -qx 'miracle_accent=miracleos.accent=F4743B' "${ENVFILE}"
    t "  /boot is still read-only" sh -c "! ${ADMIN[*]} touch '${R}/boot/x'"
    t "  reset" as_admin reset
    t "  the start menu forgets the color" sh -c "! grep -q miracle_accent '${ENVFILE}'"
else
    echo "  --   a read-only /boot can't be tried here (mounting is not allowed)"
fi

if [ "${FAILS}" -gt 0 ]; then
    echo "${FAILS} accent checks failed."
    exit 1
fi
echo "All accent checks passed."
