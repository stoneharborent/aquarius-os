#!/usr/bin/env bash
# Does each kind of computer pick the right download of Aquarius Writer and Editor?
#
# The rule is written twice, because the image build and the finished system share
# no files: aq-lib.sh (build) and aquarius-appimage-install (the app chooser). This
# runs both copies as an Intel/AMD computer and as a Mac, so they cannot drift apart.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
fake="$(mktemp -d)"
trap 'rm -rf -- "${fake}"' EXIT
printf '#!/bin/sh\necho "$FAKE_CPU"\n' > "${fake}/uname"
chmod +x "${fake}/uname"

both='aaaa  ./App-1.0-x86_64.AppImage
bbbb  ./App-1.0-aarch64.AppImage'
both_arm64='aaaa  ./App-1.0-x86_64.AppImage
bbbb  ./App-1.0-arm64.AppImage'
pc_only='aaaa  ./App-1.0-x86_64.AppImage'
unmarked='aaaa  ./App-1.0.AppImage'

check() {                       # check <file> <function> <cpu> <list> <wanted> <what>
    local got
    # Only the functions are taken out of the file, so nothing else in it runs.
    got="$(printf '%s\n' "$4" | FAKE_CPU="$3" PATH="${fake}:${PATH}" bash -c "
        $(sed -n -e '/^aq_on_arm() /p' -e "/^$2() {/,/^}/p" "$1")
        $2" || true)"
    if [ "${got}" = "$5" ]; then
        echo "  ok    $2, $3: $6"
    else
        echo "  FAIL  $2, $3: $6 — got '${got}'"
        fail=1
    fi
}

while read -r file function; do
    check "${file}" "${function}" x86_64 "${both}" 'aaaa  ./App-1.0-x86_64.AppImage' "takes the PC one"
    check "${file}" "${function}" aarch64 "${both}" 'bbbb  ./App-1.0-aarch64.AppImage' "takes the Mac one"
    check "${file}" "${function}" x86_64 "${both_arm64}" 'aaaa  ./App-1.0-x86_64.AppImage' "takes the PC one beside -arm64"
    check "${file}" "${function}" aarch64 "${both_arm64}" 'bbbb  ./App-1.0-arm64.AppImage' "takes the Mac one named -arm64"
    check "${file}" "${function}" x86_64 "${pc_only}" "${pc_only}" "today's releases still work"
    check "${file}" "${function}" aarch64 "${pc_only}" '' "refuses a PC-only release"
    check "${file}" "${function}" x86_64 "${unmarked}" "${unmarked}" "a name with no processor counts as PC"
done << 'LIST'
build_files/aq-lib.sh aq_apps_for_this_processor
system_files/usr/libexec/aquarius-appimage-install for_this_processor
LIST

exit "${fail}"
