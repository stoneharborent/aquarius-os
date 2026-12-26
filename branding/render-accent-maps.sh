#!/usr/bin/env bash
# ==============================================================================
# Re-render the accent maps
# ==============================================================================
# WHAT THEY ARE
#   The mark has one part in the accent color, and a person can choose that
#   color. Next to every finished picture of the mark there is a map: the same
#   picture, saying for every dot how much accent is in it. Red is the upper
#   shade, green the lower shade, blue the plain accent, black is "not accent".
#   build_files/accent-paint.c repaints the pictures with them.
#
# WHEN TO RUN IT
#   Every time you have run render-plymouth-assets.sh, render-about-logo.sh or
#   render-logo-png.sh. A map that belongs to an older drawing puts the color in
#   the wrong place; tests/test-accent.sh notices.
#
#   bash branding/render-accent-maps.sh
#
# NEEDS the same things as render-plymouth-assets.sh. About a minute.
# ==============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$REPO_ROOT/system_files/usr/share/miracleos/accent"
FONT_TTF="$REPO_ROOT/system_files/usr/share/fonts/sora-fonts/Sora[wght].ttf"

chrome="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
if [ ! -x "$chrome" ]; then chrome="$(command -v google-chrome || command -v chromium || true)"; fi
if [ -z "$chrome" ]; then
    echo "ERROR: Google Chrome was not found. It is what draws the pictures." >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
rm -rf "$OUT"
mkdir -p "$OUT/plymouth" "$OUT/dark" "$OUT/light"

shoot() { # shoot <page> <picture> <width> <height>
    "$chrome" --headless --disable-gpu --no-sandbox --hide-scrollbars \
        --user-data-dir="$tmp/chrome-$(basename "$2" .png)" \
        --force-device-scale-factor=1 --virtual-time-budget=1000 \
        --window-size="$3,$4" --screenshot="$2" "file://$1" > /dev/null 2>&1
    if [ ! -s "$2" ]; then
        echo "ERROR: Chrome did not write $2." >&2
        exit 1
    fi
}

echo "The startup and shutdown frames…"
node "$REPO_ROOT/branding/pour.mjs" --accent-map --out "$tmp/frames" --size 288
export -f shoot
export chrome tmp OUT
find "$tmp/frames" -name '*.html' -print0 | sort -z |
    xargs -0 -P 4 -I{} bash -c 'shoot "{}" "$OUT/plymouth/$(basename "{}" .html).png" 288 389'

echo '<!doctype html><style>html,body{margin:0;overflow:hidden;background:#00f}</style>' > "$tmp/bar.html"
shoot "$tmp/bar.html" "$OUT/plymouth/bar-fill.png" 320 3

echo "The mark on its own, and the mark with the name…"
# In the drawings the accent's two shades are plain hex colors. Every other color
# becomes black. The shades themselves are checked by tests/test-accent.sh.
map_svg() { # map_svg <drawing> <upper shade> <lower shade> <size>
    sed -E -e "s/$2/#F00/gI; s/$3/#0F0/gI; s/#[0-9a-f]{6}/#000/gI" \
        -e "s/width=\"64\" height=\"64\"/width=\"$4\" height=\"$4\"/" "$REPO_ROOT/branding/$1"
}
{
    echo '<!doctype html><style>html,body{margin:0;overflow:hidden;background:#000}svg{display:block}</style>'
    map_svg logo-midnight.svg '#69D9CA' '#04897C' 256
} > "$tmp/logo.html"
shoot "$tmp/logo.html" "$OUT/dark/aquarius-logo.png" 256 256

cp "$FONT_TTF" "$tmp/Sora.ttf"
about() { # about <drawing> <upper> <lower> <picture>. The layout of render-about-logo.sh.
    cat > "$tmp/about.html" << HTML
<!doctype html><meta charset="utf-8">
<style>
  @font-face { font-family:"Sora"; src:url("Sora.ttf") format("truetype"); font-weight:100 800; }
  html, body { margin:0; padding:0; overflow:hidden; background:#000; }
  .row { width:279px; height:80px; display:flex; align-items:center; justify-content:center; gap:12px; }
  .row svg { width:58px; height:58px; display:block; }
  .word { font-family:"Sora",sans-serif; font-weight:600; font-size:30px; letter-spacing:-0.02em;
          color:#000; line-height:1; transform:translateY(-1px); white-space:nowrap; }
</style>
<div class="row">$(map_svg "$1" "$2" "$3" 58)<span class="word">MiracleOS</span></div>
HTML
    shoot "$tmp/about.html" "$4" 279 80
}
about logo-midnight.svg '#69D9CA' '#04897C' "$OUT/dark/fedora_whitelogo_med.png"
about logo-ice.svg '#019B8D' '#066960' "$OUT/light/fedora_logo_med.png"

# Frames from before the accent appears have an all-black map. Nothing to repaint
# there, so they are left out, which makes the start a little quicker.
python3 - "$OUT" << 'PY'
import pathlib
import sys

from PIL import Image

gone = 0
for path in sorted(pathlib.Path(sys.argv[1]).rglob("*.png")):
    picture = Image.open(path).convert("RGB")
    if picture.getbbox() is None:
        path.unlink()
        gone += 1
    else:
        picture.save(path, optimize=True)
print(f"{gone} all-black maps left out")
PY
echo "Done: $(find "$OUT" -name '*.png' | wc -l) maps, $(du -sh "$OUT" | cut -f1)."
