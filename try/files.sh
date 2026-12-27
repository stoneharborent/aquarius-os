#!/usr/bin/bash
# In the virtual computer: only the cleanup. Outside, every file is compared afterwards.
log() { sed 's/^/REHEARSAL LOG  /'; }
room() { sync; df -B1 --output=used,avail /sysroot | awk -v what="$1" 'NR == 2 { printf "REHEARSAL ROOM %-34s used %6.2f GB, free %6.2f GB\n", what, $1 / 1e9, $2 / 1e9 }'; }
cd /var/rehearsal || exit 1
echo "REHEARSAL STEP 1: $(grep ^PRETTY_NAME /etc/os-release), kernel $(uname -r), $(getconf PAGESIZE) bytes a page"
echo "What this system changed in /etc:" | log
ostree admin config-diff 2>&1 | log
room "before"
SECONDS=0
echo yes | bash aquarius-mac-tidy 2>&1 | log
echo "took ${SECONDS} seconds" | log
room "after"
bash aquarius-mac-tidy 2>&1 | log
echo "REHEARSAL END"
systemctl poweroff
