#!/usr/bin/bash
# ==============================================================================
# Mac step (builder stage only) — the parts of the MiracleOS desktop
# ==============================================================================
# Runs in a throwaway Fedora container, like 74-xremap-build.sh, so that no
# compiler reaches the finished system. It leaves two things in /out:
#
#   /out/quickshell   Quickshell, the program that draws our desktop. Fedora has
#                     no package of it.
#   /out/shell        our desktop itself, from the repository aquarius-shell
#
# Both are fixed to one exact commit, in Containerfile.mac. A commit id is a
# checksum of everything in it, so it can't quietly become something else.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

fetch() {           # fetch ADDRESS COMMIT FOLDER
    git init -q "$3"
    git -C "$3" fetch -q --depth 1 "$1" "$2"
    git -C "$3" checkout -q FETCH_HEAD
    if [ "$(git -C "$3" rev-parse HEAD)" = "$2" ]; then ok "$1 at $2"; else bad "$1 is not at $2"; fi
}

say "Installing the compiler"
aq_dnf install git cmake ninja-build gcc-c++ pkgconf-pkg-config spirv-tools \
    qt6-qtbase-devel qt6-qtbase-private-devel qt6-qtdeclarative-devel \
    qt6-qtwayland-devel qt6-qtshadertools-devel qt6-qtsvg-devel \
    wayland-devel wayland-protocols-devel libdrm-devel \
    mesa-libgbm-devel vulkan-headers pipewire-devel pam-devel \
    polkit-devel glib2-devel cli11-devel jemalloc-devel

say "Our desktop"
fetch https://github.com/stoneharborent/aquarius-shell.git "${AQUARIUS_SHELL_COMMIT}" /out/shell
rm -rf /out/shell/.git

say "Quickshell"
fetch https://github.com/quickshell-mirror/quickshell.git "${QUICKSHELL_COMMIT}" /var/tmp/quickshell
git -C /var/tmp/quickshell apply --verbose /out/shell/session/miracleos/quickshell.patch
# The same switches as aquarius-shell's harness/mac-engine/Containerfile, which is
# what all of the desktop's checks run on.
cmake -S /var/tmp/quickshell -B /var/tmp/quickshell/build -GNinja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DCMAKE_INSTALL_LIBDIR=lib64 \
    -DDISTRIBUTOR="MiracleOS" \
    -DDISTRIBUTOR_DEBUGINFO_AVAILABLE=OFF \
    -DCRASH_HANDLER=OFF \
    -DHYPRLAND=OFF -DHYPRLAND_IPC=OFF -DHYPRLAND_GLOBAL_SHORTCUTS=OFF \
    -DHYPRLAND_FOCUS_GRAB=OFF -DHYPRLAND_SURFACE_EXTENSIONS=OFF \
    -DSCREENCOPY_HYPRLAND_TOPLEVEL=OFF \
    -DI3=OFF -DI3_IPC=OFF -DX11=OFF -DBUILD_TESTING=OFF
cmake --build /var/tmp/quickshell/build
DESTDIR=/out/quickshell cmake --install /var/tmp/quickshell/build
rpm -q --queryformat '%{VERSION}\n' qt6-qtbase > /out/qt-version
if [ -x /out/quickshell/usr/bin/quickshell ]; then ok "Quickshell is compiled"; else bad "there is no Quickshell"; fi

aq_finish "The parts of the MiracleOS desktop"
