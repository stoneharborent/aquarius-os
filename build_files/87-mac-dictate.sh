#!/usr/bin/bash
# ==============================================================================
# Mac step — dictation on the Neural Engine
# ==============================================================================
# Runs ONLY in the Mac image (Containerfile.mac).
#
# Control-Command-D, speak, Control-Command-D again: the words are typed where
# the cursor is. Everything happens on the Mac, nothing is sent anywhere.
#
#   /usr/bin/aquarius-dictate             what the shortcut starts (mac_files/)
#   aquarius-dictate.service              listens and writes; starts on first use
#   /usr/libexec/aquarius/vane-dictate    the program in that service
#   /usr/libexec/aquarius/eitype          does the typing
#   /usr/share/aquarius/speech/moonshine-base   the speech model, about 150 MB
#
# The two programs come from 73-mac-dictate-build.sh (/ctx-dictate), the model
# from mac-speech-model.sh (/ctx-speech). Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

if ! aq_on_arm; then
    echo "AQUARIUS ERROR: this step is only for the Mac image." >&2
    exit 1
fi

SPEECH="/usr/share/aquarius/speech/moonshine-base"

say "The programs"
for program in vane-dictate eitype; do
    install -D -m 0755 "/ctx-dictate/bin/${program}" "/usr/libexec/aquarius/${program}"
    install -d -m 0755 "/usr/share/licenses/${program}"
    install -m 0644 "/ctx-dictate/licenses/${program}"/* "/usr/share/licenses/${program}/"
done
if ldd /usr/libexec/aquarius/eitype | grep 'not found'; then bad "eitype misses a library"; else ok "eitype has every library it needs"; fi
# wl-copy is for when typing isn't possible: the words go to the clipboard.
aq_dnf install wl-clipboard
for tool in pw-record notify-send wl-copy; do
    if aq_have "${tool}"; then ok "${tool} is here"; else bad "${tool} is missing"; fi
done

say "The speech model"
install -d -m 0755 "${SPEECH}"
cp -a /ctx-speech/. "${SPEECH}/"
chmod -R u=rwX,go=rX "${SPEECH}"
if (cd "${SPEECH}" && sha256sum --check --quiet --strict SHA256SUMS); then ok "it arrived whole: $(du -sh "${SPEECH}" | cut -f1)"; else bad "the speech model is damaged"; fi
aq_file_has "${SPEECH}/manifest.json" '"model_type": "moonshine"' "it is the model we chose"
aq_file_has "${SPEECH}/manifest.json" '"target": "h17"' "made for the MacBook Neo's Neural Engine"
aq_file_has "${SPEECH}/WHERE-FROM.txt" 'MIT licence' "it says where it came from"

say "The shortcut"
# GNOME keeps each extra shortcut in a place that its ordinary defaults files
# cannot reach, so this uses the system-wide settings database. It is only a
# default: whatever somebody changes in Settings wins.
KEYS="org/gnome/settings-daemon/plugins/media-keys"
aq_file_has /etc/dconf/profile/user '^system-db:distro$' "the system-wide settings database is read"
install -d -m 0755 /etc/dconf/db/distro.d
cat > /etc/dconf/db/distro.d/50-aquarius-dictate << TEXT
# Dictation on a Mac. Written by build_files/87-mac-dictate.sh.
[${KEYS}/custom-keybindings/aquarius-dictate]
name='Dictate'
command='/usr/bin/aquarius-dictate'
binding='<Control><Super>d'

[${KEYS}]
custom-keybindings=['/${KEYS}/custom-keybindings/aquarius-dictate/']
TEXT
# Two lists would not be added together: the later file would win.
if grep -rl '^custom-keybindings=' /etc/dconf/db/*.d | grep -v 50-aquarius-dictate; then bad "something else also sets the list of extra shortcuts"; else ok "nothing else sets the list of extra shortcuts"; fi
dconf update

say "aquarius-dictate"
python3 -B /ctx/tests/test-dictate.py
aq_finish "Dictation"
