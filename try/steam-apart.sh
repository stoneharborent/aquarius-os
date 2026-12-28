#!/usr/bin/bash
# ==============================================================================
# Does Steam cope when its games sit in a part of the disk of their own?
# ==============================================================================
# steamcmd is Valve's own program with the same download code as Steam. It works
# without an account for a few things that Valve gives away. This lets it
# install, repair, update and remove them in four arrangements of the folder
# "steamapps", and writes down which files it moves from where to where:
#
#   1 as today      ordinary folders
#   2 common        only "common" (the games) is a part of its own (a subvolume)
#   3 plan          like 2, and "downloading" and "temp" are links into it
#   4 all           the whole of "steamapps" is a part of its own
#
# Changes nothing outside a pretend disk. Only for GitHub's computers.
# ==============================================================================
set -euo pipefail

TOP=/neo
HOME_DIR="${TOP}/home"
OUT="${PWD}/out"
SMALL=1007            # Steamworks SDK Redist
TOOL=1070560          # Steam Linux Runtime, many small files and links
ITEM="4000 557962238" # a small add-on from the Workshop
mkdir -p "${OUT}"
chown runner "${OUT}"

say() { printf '\n=== %s %s\n' "$(date -u +%H:%M:%S)" "$*"; }

as_me() { sudo -u runner env HOME="${HOME_DIR}" "$@"; }

# steam NAME ARGUMENTS...: one run of steamcmd, with its file moves written down.
steam() {
    local name="$1" status=0
    shift
    as_me strace -f -qq --seccomp-bpf -s 500 -o "${OUT}/${name}.moves" \
        -e trace=rename,renameat,renameat2,link,linkat,symlink,symlinkat,mkdir,mkdirat,rmdir,copy_file_range \
        "${HOME_DIR}/steamcmd/steamcmd.sh" +login anonymous "$@" +quit > "${OUT}/${name}.log" 2>&1 || status=$?
    echo "--- ${name}: steamcmd ended with ${status}"
    grep -E 'Success|ERROR|Error|error|Downloaded item|fully installed' "${OUT}/${name}.log" | sort | uniq -c | head -n 12 || true
    python3 -I try/steam-moves.py "${OUT}/${name}.moves" "${STEAM:-}"
}

fresh() {   # fresh STATE: go back to a saved state of the home folder
    btrfs subvolume list -o "${HOME_DIR}" 2> /dev/null | awk '{ print $NF }' | sort -r |
        while read -r nested; do btrfs subvolume delete "${TOP}/${nested}" > /dev/null; done
    btrfs subvolume delete "${HOME_DIR}" > /dev/null
    btrfs subvolume snapshot "${TOP}/$1" "${HOME_DIR}" > /dev/null
}
save() { btrfs subvolume snapshot -r "${HOME_DIR}" "${TOP}/$1" > /dev/null; }

list() {    # list NAME: every file that is installed now, with its checksum
    (cd "${STEAM}/steamapps/common" 2> /dev/null &&
        find . -path './.aquarius' -prune -o \( -type f -exec sha256sum {} + \) -o \( -type l -printf 'link %p -> %l\n' \)) |
        sort -k 2 > "${OUT}/$1.list" || true
    printf '    %s files installed\n' "$(wc -l < "${OUT}/$1.list")"
    if [ -s "${OUT}/1-${1#*-}.list" ] && [ "${1%%-*}" != 1 ]; then
        if cmp -s "${OUT}/$1.list" "${OUT}/1-${1#*-}.list"; then echo "    SAME as in arrangement 1"; else echo "    DIFFERENT from arrangement 1:"; diff "${OUT}/1-${1#*-}.list" "${OUT}/$1.list" | head -n 6; fi
    fi
}

apart() {   # apart FOLDER: make it a subvolume, with everything that is in it
    as_me btrfs subvolume create "$1.new" > /dev/null
    if [ -d "$1" ]; then as_me cp -a --reflink=always "$1/." "$1.new/"; as_me rm -rf "$1"; fi
    as_me mv -T "$1.new" "$1"
}
into_common() {  # into_common NAME: the folder moves into "common", a link stays
    as_me mkdir -p "${STEAM}/steamapps/common/.aquarius"
    if [ -d "${STEAM}/steamapps/$1" ]; then
        as_me cp -a --reflink=always "${STEAM}/steamapps/$1" "${STEAM}/steamapps/common/.aquarius/"
        as_me rm -rf "${STEAM}/steamapps/$1"
    else
        as_me mkdir "${STEAM}/steamapps/common/.aquarius/$1"
    fi
    as_me ln -s "common/.aquarius/$1" "${STEAM}/steamapps/$1"
}
arrange() {
    as_me mkdir -p "${STEAM}/steamapps"
    case "$1" in
        1) ;;
        2) apart "${STEAM}/steamapps/common" ;;
        3) apart "${STEAM}/steamapps/common"; into_common downloading; into_common temp ;;
        4) apart "${STEAM}/steamapps" ;;
    esac
}

show() {
    (cd "${STEAM}/steamapps" && ls -la --time-style=+ | sed 's/^/    /'; stat -c '    %n inode %i' common downloading temp 2> /dev/null || true)
}

everything() {   # everything NUMBER: repair, update, Workshop, remove, install again
    local n="$1" victim
    victim="$(find "${STEAM}/steamapps/common/" -path '*/.aquarius' -prune -o -type f -size +1M -printf '%s %p\n' | sort -rn | head -n 1 | cut -d ' ' -f 2-)"
    echo "    damaging ${victim##*/common/}"
    as_me dd if=/dev/zero of="${victim}" bs=1 count=4096 seek=300000 conv=notrunc status=none
    as_me find "${STEAM}/steamapps/common/" -path '*/.aquarius' -prune -o -type f -name '*.txt' -exec rm -- {} +
    steam "$n-repair" +app_update "${TOOL}" validate +app_update "${SMALL}" validate
    list "$n-repair"
    steam "$n-update" +app_update "${TOOL}" -beta "${BRANCH}"
    list "$n-update"
    steam "$n-workshop" +workshop_download_item ${ITEM}
    find "${STEAM}/steamapps/workshop" -type f -printf '    %P %s\n' | sort | head -n 8
    steam "$n-remove" +app_uninstall "${TOOL}" +app_uninstall "${SMALL}"
    list "$n-remove"
    show
    steam "$n-again" +app_update "${SMALL}" +app_update "${TOOL}"
    list "$n-again"
    show
}

say "The pretend disk"
truncate -s 40G "${OUT}/disk.raw"
mkfs.btrfs -q "${OUT}/disk.raw"
mkdir -p "${TOP}"
mount -o loop,compress=zstd:1 "${OUT}/disk.raw" "${TOP}"
btrfs subvolume create "${HOME_DIR}" > /dev/null
chown runner:runner "${HOME_DIR}"

say "steamcmd"
as_me mkdir "${HOME_DIR}/steamcmd"
curl -fsSL https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz | as_me tar -xz -C "${HOME_DIR}/steamcmd"
as_me "${HOME_DIR}/steamcmd/steamcmd.sh" +quit > "${OUT}/first.log" 2>&1 || true
tail -n 3 "${OUT}/first.log"
save state-0

say "1 as today: install"
steam 1-install +app_update "${SMALL}" +app_update "${TOOL}"
STEAM="$(dirname "$(dirname "$(find "${HOME_DIR}" -name "appmanifest_${SMALL}.acf" -print -quit)")")"
echo "Steam's folder here: ${STEAM}"
python3 -I try/steam-moves.py "${OUT}/1-install.moves" "${STEAM}"
list 1-install
show
save state-1

as_me "${HOME_DIR}/steamcmd/steamcmd.sh" +login anonymous +app_info_update 1 +app_info_print "${TOOL}" +quit > "${OUT}/info.log" 2>&1 || true
python3 -I - "${OUT}/info.log" <<'PY' | tee "${OUT}/branches"
import re, sys
text = open(sys.argv[1], errors="replace").read()
found = re.search(r'"branches"\s*\{(.*?)\n\t\t\}', text, re.S)
for name, body in re.findall(r'"([^"]+)"\s*\{([^{}]*)\}', found.group(1) if found else ""):
    print(name, "needs-password" if "pwdrequired" in body else "open", *re.findall(r'"buildid"\s*"(\d+)"', body))
PY
PUBLIC="$(awk '$1 == "public" { print $3 }' "${OUT}/branches")"
BRANCH="$(awk -v p="${PUBLIC}" '$1 != "public" && $2 == "open" && $3 != p { print $1; exit }' "${OUT}/branches")"
echo "updating means: from the public branch (${PUBLIC}) to ${BRANCH:-nothing}"

say "1 as today: everything else"
everything 1

for number in 2 3 4; do
    say "${number}: the games were installed before the change, as on the Neo"
    fresh state-1
    arrange "${number}"
    show
    list "${number}-install"
    everything "${number}"
    btrfs subvolume snapshot -r "${HOME_DIR}" "${TOP}/look" > /dev/null
    echo "    a snapshot of the home folder holds $(find "${TOP}/look${STEAM#"${HOME_DIR}"}/steamapps/common" -type f 2> /dev/null | wc -l) files of the games"
    btrfs subvolume delete "${TOP}/look" > /dev/null
done

say "3 plan: before the very first game"
fresh state-0
arrange 3
steam 5-install +app_update "${SMALL}" +app_update "${TOOL}"
cp "${OUT}/1-install.list" "${OUT}/1-first.list"; cp "${OUT}/5-install.moves" "${OUT}/5-first.moves"
list 5-first
show

say "3 plan: a download is cut off, then the change, then the download goes on"
fresh state-0
as_me timeout --signal=KILL 25 "${HOME_DIR}/steamcmd/steamcmd.sh" +login anonymous +app_update "${TOOL}" +quit > "${OUT}/6-cut.log" 2>&1 || true
pkill -KILL -u runner steamcmd || true
grep -E 'progress' "${OUT}/6-cut.log" | tail -n 1 || true
du -sh "${STEAM}/steamapps/downloading" 2> /dev/null || true
arrange 3
steam 6-resume +app_update "${TOOL}" +app_update "${SMALL}"
cp "${OUT}/1-install.list" "${OUT}/1-resumed.list"
list 6-resumed
show
say "The end"
