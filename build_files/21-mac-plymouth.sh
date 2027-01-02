#!/usr/bin/bash
# ==============================================================================
# Mac step — the startup picture's program, with one change
# ==============================================================================
# Puts the packages from 21-mac-plymouth-build.sh in place of Aurora's. It comes
# before step 80, which copies this program into the ramdisk.
# Why: mac_files/patches/plymouth/README.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

say "The startup picture's program"
theirs="$(rpm -q --queryformat '%{VERSION}-%{RELEASE}' plymouth)"
ours="$(rpm -qp --queryformat '%{VERSION}-%{RELEASE}' /ctx-plymouth/plymouth.rpm)"
echo "  Aurora's ${theirs}, ours ${ours}"
if [ "${ours}" != "${theirs}.miracle1" ]; then
    bad "ours is not made from the Plymouth that Aurora has today"
    aq_finish "The startup picture's program"
fi

# All that are in the image already, and nothing more. rpm and not dnf: Aurora's
# packages only let dnf replace them with other packages of Aurora's.
replace=()
while read -r name; do
    if [ -e "/ctx-plymouth/${name}.rpm" ]; then replace+=("/ctx-plymouth/${name}.rpm"); fi
done < <(rpm -qa --queryformat '%{NAME}\n' 'plymouth*')
# They were built a moment ago in this same build and nobody signed them, so rpm is
# told not to look for a signature on these. Their contents are still checked.
rpm -U --nosignature "${replace[@]}"

for name in plymouth plymouth-core-libs plymouth-graphics-libs plymouth-plugin-script; do
    if [ "$(rpm -q --queryformat '%{VERSION}-%{RELEASE}' "${name}")" = "${ours}" ]; then
        ok "${name} ${ours}"
    else
        bad "${name} is still $(rpm -q "${name}")"
    fi
done
aq_finish "The startup picture's program"
