#!/usr/bin/env bash
# ==============================================================================
# Does Miracle Drive's part in the background start, sign in and sync?
# ==============================================================================
# With a pretend Drive on the same computer (pretend-drive.py), a home folder of its
# own and no desktop. Build step 83 runs it in the image. It runs on any computer that
# has Miracle Drive, and never touches the one that somebody uses there:
#
#     tests/test-miracle-drive.sh
# ==============================================================================
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d)"
drive="" service=""
trap 'kill ${drive} ${service} 2> /dev/null || true; rm -rf "${work}"' EXIT
export HOME="${work}/home" XDG_RUNTIME_DIR="${work}/run"
unset XDG_STATE_HOME XDG_CONFIG_HOME XDG_DATA_HOME
mkdir -m 700 "${HOME}" "${XDG_RUNTIME_DIR}"
folder="${HOME}/Miracle Drive"
fails=0
t() {
    if "${@:2}" > "${work}/said" 2>&1; then echo "  OK   $1"; else
        echo "  FAIL $1"
        tail -n 8 "${work}/said" "${work}/service.txt" | sed 's/^/       /'
        fails=1
    fi
}
soon() { for _ in $(seq 150); do if "$@"; then return 0; fi; sleep 0.2; done; return 1; }

python3 -I "${here}/pretend-drive.py" 18787 "${work}/arrived" &
drive=$!
aquarius-sync serve > "${work}/service.txt" 2>&1 &
service=$!
t "it starts, and nobody is signed in"          soon grep -q "Not signed in yet" "${work}/service.txt"
t "its folder is to be called Miracle Drive"    sh -c "aquarius-sync | grep -F '${folder}'"
t "but only once somebody is signed in"         test ! -e "${folder}"
t "somebody signs in"                           soon sh -c 'echo a-good-password | aquarius-sync login --server http://127.0.0.1:18787 --email mara@example.com --password-stdin'
t "what is in the Drive comes"                  soon grep "first light" "${folder}/Dawn/notes.txt"
echo "take two" > "${folder}/Dawn/more.txt" || true
t "what is made here goes there"                soon grep "take two" "${work}/arrived/more.txt"
awk '/VmRSS/ { printf "       its memory: %.0f MB\n", $2 / 1000 }' "/proc/${service}/status" || true
kill "${service}" || true
t "it ends when it is told to"                  wait "${service}"
exit "${fails}"
