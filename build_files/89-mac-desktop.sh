#!/usr/bin/bash
# ==============================================================================
# Mac step — the MiracleOS desktop, next to GNOME
# ==============================================================================
# Runs ONLY in the Mac image (Containerfile.mac).
#
# Adds our own desktop as a second choice at the login screen: the gear shows
# "GNOME" and "MiracleOS". GNOME stays the one that starts unless somebody picks
# ours, so an update alone changes nothing about how a Mac looks.
#
# Our desktop stands on GNOME's engine. What goes where is decided by the desktop
# itself, in its session/miracleos/install.sh. This step brings what that needs,
# and looks at the result.
#
# It comes after the steps that check that only GNOME is on the menu (40 and 71).
# On the PC images that is still so.
#
# Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

say "Qt, which draws our desktop, and letters for the web"
rpm -qa | LC_ALL=C sort > /tmp/before.txt
# The first start and Settings offer every language, so the image has to speak them. And
# without the last one, Japanese, Chinese and Korean pages are little boxes.
aq_dnf install --setopt=install_weak_deps=False \
    qt6-qtbase qt6-qtbase-gui qt6-qtdeclarative qt6-qtwayland qt6-qtsvg jemalloc \
    glibc-all-langpacks brightnessctl google-noto-sans-cjk-vf-fonts
rpm -qa | LC_ALL=C sort > /tmp/after.txt
if [ -z "$(LC_ALL=C comm -23 /tmp/before.txt /tmp/after.txt)" ]; then
    ok "no other package changed"
else
    bad "adding Qt replaced: $(LC_ALL=C comm -23 /tmp/before.txt /tmp/after.txt | tr '\n' ' ')"
fi
# Quickshell uses parts of Qt that change with every version.
if [ "$(rpm -q --queryformat '%{VERSION}' qt6-qtbase)" = "$(cat /ctx-desktop/qt-version)" ]; then
    ok "it is the Qt that Quickshell was compiled with"
else
    bad "Quickshell was compiled with Qt $(cat /ctx-desktop/qt-version), and this is $(rpm -q qt6-qtbase)"
fi

say "Our desktop"
cp -a /ctx-desktop/quickshell/. /
bash /ctx-desktop/shell/session/miracleos/install.sh /ctx-desktop/shell

say "Looking at the result"
if quickshell --version; then ok "Quickshell starts"; else bad "Quickshell doesn't start"; fi
for file in /usr/share/aquarius-shell/miracle.qml /usr/bin/miracleos-desktop /usr/libexec/miracleos-session \
            /usr/share/gnome-shell/modes/aquarius.json /usr/lib/systemd/user/miracleos-desktop.service \
            /etc/dconf/db/miracleos /usr/share/xdg-desktop-portal/portals/miracleos.portal \
            /usr/share/aquarius-shell/files.qml /usr/bin/miracleos-files /usr/libexec/miracleos-file-manager \
            /usr/share/applications/miracleos-files.desktop /usr/share/applications/miracleos-mimeapps.list \
            /usr/bin/miracleos-browser /usr/share/applications/miracleos-browser.desktop \
            /usr/lib/miracleos-browser/firefox /usr/lib/miracleos-browser/miracle/start.mjs /usr/lib/miracleos-browser/stamp; do
    if [ -s "${file}" ]; then ok "${file}"; else bad "${file} is missing"; fi
done
offered="$(grep -LE '^(NoDisplay|Hidden)=true' /usr/share/wayland-sessions/*.desktop | sed 's|.*/||; s|\.desktop$||' | sort | tr '\n' ' ')"
case "${offered}" in
    "gnome miracleos " | "gnome gnome-wayland miracleos ") ok "the login screen offers GNOME and MiracleOS" ;;
    *) bad "the login screen offers: ${offered}" ;;
esac
if fc-list | grep "Figtree" > /dev/null; then ok "the desktop's letters are installed"; else bad "Figtree is missing"; fi

if [ -n "$(fc-list ':lang=ja' family)" ]; then ok "and Japanese has letters, too"; else bad "Japanese has no letters"; fi

aq_finish "The MiracleOS desktop"
