#!/usr/bin/bash
# ==============================================================================
# Mac step (builder stage only) — the startup picture's program, with one change
# ==============================================================================
# Runs in a throwaway Fedora container, like 74-xremap-build.sh. It takes Aurora's
# own recipe for Plymouth, from the same day as the rest of Aurora's packages, adds
# the change in mac_files/patches/plymouth, and builds the packages again.
# Why: mac_files/patches/plymouth/README.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

AURORA="https://github.com/aurora-silicon/fedora-aurora.git"
OURS="/ctx/mac_files/patches/plymouth"
PATCH="0001-Stop-the-frame-timer-of-a-freed-splash.patch"
TOP="/tmp/rpmbuild"

say "Installing the tools"
aq_dnf install rpm-build git-core python3 curl bzip2 'dnf5-command(builddep)'

say "Aurora's recipe"
git init --quiet /tmp/aurora
git -C /tmp/aurora fetch --quiet --depth 1 "${AURORA}" "${AURORA_SNAPSHOT:-HEAD}"
git -C /tmp/aurora checkout --quiet --detach FETCH_HEAD
ok "${AURORA_SNAPSHOT:-today}, $(git -C /tmp/aurora rev-parse HEAD)"

mkdir -p "${TOP}/SOURCES" /out
cp /tmp/aurora/packages/plymouth/* "${OURS}/${PATCH}" "${OURS}/test-freed-splash.c" "${TOP}/SOURCES/"

# Aurora writes down where the source is and what its fingerprint must be.
read -r url archive sha < <(python3 -c '
import json
p = json.load(open("/tmp/aurora/sources.json"))["plymouth"]
print(p["source_url"], p["archive_file"], p["sha256"])')
curl -fsSL --retry 5 --retry-all-errors -o "${TOP}/SOURCES/${archive}" "${url}"
echo "${sha}  ${TOP}/SOURCES/${archive}" | sha256sum -c -

say "Adding our change to it"
python3 - "${TOP}/SOURCES/plymouth.spec" "${PATCH}" << 'PY'
import re
import sys

path, patch = sys.argv[1:]
spec = open(path).read()


def once(pattern, new):
    global spec
    spec, n = re.subn(pattern, new, spec, flags=re.M)
    if n != 1:
        sys.exit(f"AQUARIUS ERROR: Aurora's recipe changed: {pattern!r} is in it {n} times")


# A number of its own, so that it is never mistaken for Aurora's.
once(r"^(Release: .*)$", r"\1.miracle1")
last = [m.end() for m in re.finditer(r"^Patch\d*:.*$", spec, flags=re.M)][-1]
spec = spec[:last] + f"\nPatch: {patch}\nSource90: test-freed-splash.c" + spec[last:]
once(r"^%install$", r"""%{__cc} -D_GNU_SOURCE -Wall \
    -I. -Isrc/libply -Isrc/libply-splash-core \
    %{SOURCE90} -o test-freed-splash \
    -L%{_vpath_builddir}/src/libply-splash-core -L%{_vpath_builddir}/src/libply \
    -Wl,-rpath,$PWD/%{_vpath_builddir}/src/libply-splash-core \
    -Wl,-rpath,$PWD/%{_vpath_builddir}/src/libply \
    -lply-splash-core -lply
printf '[Plymouth Theme]\\nName=Test\\nModuleName=details\\n' > freed.plymouth
MALLOC_PERTURB_=165 timeout 15s ./test-freed-splash "$PWD/freed.plymouth" \
    "$PWD/%{_vpath_builddir}/src/plugins/splash/details/"

%install""")
open(path, "w").write(spec)
PY

say "Building, with Aurora's own tests and ours"
aq_dnf builddep "${TOP}/SOURCES/plymouth.spec"
rpmbuild -bb --define "_topdir ${TOP}" --define "vendor MiracleOS" "${TOP}/SOURCES/plymouth.spec" > /tmp/plymouth.log 2>&1 \
    || { tail -n 80 /tmp/plymouth.log; exit 1; }
if grep -q "nothing was drawn after the splash was freed" /tmp/plymouth.log; then
    ok "nothing is drawn any more once the picture is gone"
else
    bad "our own test didn't run"
fi

# Without the version in the name, so that the next step can ask for them by name.
find "${TOP}/RPMS" -name '*.rpm' ! -name '*-debug*' ! -name '*-devel-*' | while read -r rpm; do
    cp "${rpm}" "/out/$(rpm -qp --queryformat '%{NAME}' "${rpm}").rpm"
done
ls -l /out
aq_finish "The startup picture's program"
