#!/usr/bin/bash
# =============================================================================
# test-keys-arrive.sh — does Command-C really arrive as Control-C?
# =============================================================================
# WHAT THIS PROVES
#
# Every line of tests/keys-arrive.table: the app in front, the keys that somebody
# presses, and what arrives. The answer comes from the real keyboard program
# (xremap, in the version that is in the image) with the real rules
# (system_files/usr/share/aquarius/keys/mac.yaml).
#
# WHY IT IS THERE
#
# Until 2026-12-29 the build only checked that certain lines are in the rules and
# certain others aren't. By those checks Control-Command-Q locked the screen. On a
# keyboard it asked for a black text screen, because the rule for Command-Q took
# it as well. Reading rules isn't the same as pressing keys.
#
# HOW TO RUN IT
#   ./tests/test-keys-arrive.sh        (needs git, cargo and a minute)
#
# Not covered: whether an app then does what it should, and whether the program
# gets hold of a keyboard at all. That is the list in docs/restart/aquarius-keys.md.
# =============================================================================
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
said() { sed -n "s/^$1=\"\${$1:-\(.*\)}\"\$/\1/p" "${HERE}/build_files/74-xremap-build.sh"; }
VERSION="$(said XREMAP_VERSION)"
COMMIT="$(said XREMAP_COMMIT)"
SRC="$(mktemp -d)"
trap 'rm -rf "${SRC}"' EXIT

echo "xremap ${VERSION}, the version that is in the image"
git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v${VERSION}" https://github.com/xremap/xremap.git "${SRC}"
if [ "$(git -C "${SRC}" rev-parse HEAD)" != "${COMMIT}" ]; then
    echo "FAIL: v${VERSION} isn't the commit that the image is built from. See build_files/74-xremap-build.sh."
    exit 1
fi
cp "${HERE}/tests/keys-arrive.rs" "${SRC}/src/tests/keys_arrive.rs"
echo "mod keys_arrive;" >> "${SRC}/src/tests/mod.rs"

cd "${SRC}"
AQ_RULES="${HERE}/system_files/usr/share/aquarius/keys/mac.yaml" AQ_TABLE="${HERE}/tests/keys-arrive.table" \
    cargo test --quiet --locked --lib keys_arrive -- --nocapture | sed '/^application-client:/d'
echo "Every key arrives where it should."
