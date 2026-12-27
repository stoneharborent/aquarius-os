#!/usr/bin/bash
# ==============================================================================
# Mac step (builder stage only) — compiling the two programs behind dictation
# ==============================================================================
# Runs in a throwaway Fedora container, like 74-xremap-build.sh. Only what it
# leaves in /out reaches AquariusOS. Neither program is packaged for Fedora.
#
#   vane-dictate  listens to the microphone and turns speech into text on the
#                 Mac's Neural Engine. github.com/niteria/vane-dictate
#   eitype        types that text into the window you are in, with GNOME's
#                 permission. crates.io/crates/eitype
#
# Royce approved vane-dictate for the Mac test version on 2026-12-25. It is a
# young program by one author, which is why it is held at one exact commit.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

DICTATE_COMMIT="6c3b63bfd4a7eaa4ea83a5f3a6973310518034f0"
# The part it borrows from Aurora's Neural Engine compiler. The same commit as
# in mac-speech-model.sh, so the program and the model speak the same language.
VANE_COMMIT="3176eeb1f48345aa85e2194e72446bdb43e39c91"
EITYPE_VERSION="0.2.2"
EITYPE_SHA256="d23fca608db0989e00cd562a8966ee6b5192f07ec84ed1a4564909d146b54471"
OUT="/out"
aq_file_has "$(dirname "$0")/mac-speech-model.sh" "^VANE_COMMIT=\"${VANE_COMMIT}\"" "the speech model is made with the same vane"

say "Installing the compilers"
aq_dnf install cargo gcc git-core golang libxkbcommon-devel pkgconf-pkg-config rust

at_commit() { # at_commit <address> <commit> <folder>
    git init --quiet "$3"
    git -C "$3" fetch --quiet --depth 1 "$1" "$2"
    git -C "$3" checkout --quiet --detach FETCH_HEAD
    if [ "$(git -C "$3" rev-parse HEAD)" != "$2" ]; then
        echo "AQUARIUS ERROR: $1 did not give the commit we asked for." >&2
        exit 1
    fi
    ok "$1 at $2"
}

say "vane-dictate"
at_commit https://github.com/niteria/vane-dictate.git "${DICTATE_COMMIT}" /tmp/vane-dictate
at_commit https://github.com/aurora-silicon/vane.git "${VANE_COMMIT}" /tmp/vane
(
    cd /tmp/vane-dictate
    go mod edit -replace=github.com/aurora-silicon/vane=/tmp/vane
    # Nothing else may be fetched: it has no other building blocks.
    export GOFLAGS=-mod=mod GOPROXY=off CGO_ENABLED=0
    # Its own tests. One of them sometimes trips over its own clean-up ("directory
    # not empty", seen once in 14 runs on 2026-12-25), so a failure gets two more
    # tries. A real fault fails all three.
    go test ./internal/... || go test ./internal/... || go test ./internal/...
    go build -trimpath -o "${OUT}/bin/vane-dictate" ./cmd/vane-dictate
)
"${OUT}/bin/vane-dictate" --help 2>&1 | head -n 3
ok "vane-dictate is built and its own tests pass"

say "eitype ${EITYPE_VERSION}"
curl --fail --location --silent --show-error --retry 3 --output /tmp/eitype.crate \
    "https://static.crates.io/crates/eitype/eitype-${EITYPE_VERSION}.crate"
echo "${EITYPE_SHA256}  /tmp/eitype.crate" | sha256sum -c -
mkdir /tmp/eitype
tar -xzf /tmp/eitype.crate -C /tmp/eitype --strip-components=1
(cd /tmp/eitype && cargo build --release --locked --bin eitype)
install -D -m 0755 /tmp/eitype/target/release/eitype "${OUT}/bin/eitype"
"${OUT}/bin/eitype" --version

say "Licences"
install -D -m 0644 /tmp/eitype/LICENSE "${OUT}/licenses/eitype/LICENSE"
install -D -m 0644 /tmp/vane/LICENSE "${OUT}/licenses/vane-dictate/LICENSE.vane"
# Its author declares MIT in two files but has not added the licence's text, so
# this says where that is written and does not make up a text.
aq_file_has /tmp/vane-dictate/contrib/omarchy/PKGBUILD "^license=.*MIT" "vane-dictate says it is MIT"
cat > "${OUT}/licenses/vane-dictate/README" << TEXT
vane-dictate, https://github.com/niteria/vane-dictate
Commit ${DICTATE_COMMIT}, unchanged.
Its author declares the MIT licence in contrib/omarchy/PKGBUILD and flake.nix.
The project had no LICENSE file at that commit.
It contains parts of vane, see LICENSE.vane.
TEXT
aq_finish "Building the dictation programs"
