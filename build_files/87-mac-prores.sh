#!/usr/bin/bash
# ==============================================================================
# Mac step — Apple's ProRes engine
# ==============================================================================
# Runs ONLY in the Mac image (Containerfile.mac).
#
# These Macs have a part of the chip that does nothing but ProRes. ffmpeg, the
# program that converts video, can use it only with a change that Aurora made.
#
# WHY THERE ARE TWO FFMPEGS. Aurora's ffmpeg has that change, but it is built
# from Fedora's recipe, without the full H.264 and H.265 makers. The one every
# AquariusOS has (step 20) is the other way round. Only one can be installed, so
# the full one stays, and Aurora's is unpacked into a folder of its own:
#
#     /usr/lib/aquarius/prores
#
# Nothing finds it there by accident. Two of our programs know the way:
#     aquarius-prores   makes ProRes files with the engine
#     aq codecs         says whether the engine works on this Mac
#
# It is downloaded from Aurora's software source and its signature is checked,
# the same as every other Aurora package.
# Guide: docs/restart/mac.md.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

if ! aq_on_arm; then
    echo "AQUARIUS ERROR: this step is only for the Mac image." >&2
    exit 1
fi

HOME_OF_IT="/usr/lib/aquarius/prores"
RUN_IT="/usr/libexec/aquarius-prores-ffmpeg"
WORK="$(mktemp -d)"
AQ_PARTS=(ffmpeg-free libavcodec-free libavdevice-free libavfilter-free
    libavformat-free libavutil-free libswresample-free libswscale-free)

say "Fetching Aurora's ffmpeg"
"${AQ_DNF}" -q repoquery --repo=aurora --arch=aarch64 --latest-limit=1 --location "${AQ_PARTS[@]}" \
    | grep '^https://' | sort -u > "${WORK}/addresses.txt"
sed 's/^/  /' "${WORK}/addresses.txt"
if [ "$(wc -l < "${WORK}/addresses.txt")" -ne "${#AQ_PARTS[@]}" ]; then
    echo "AQUARIUS ERROR: expected ${#AQ_PARTS[@]} packages from Aurora, one per part." >&2
    exit 1
fi
while read -r address; do
    file="${WORK}/$(basename "${address}")"
    curl --fail --location --silent --show-error --retry 3 --output "${file}" "${address}"
    # Prints "digests signatures OK" for a good one, "digests OK" for one that
    # is not signed at all, so the word has to be looked for.
    answer="$(rpmkeys --checksig "${file}" || true)"
    if [[ "${answer}" == *"signatures OK"* ]]; then
        ok "signed by Aurora: $(basename "${file}")"
    else
        echo "AQUARIUS ERROR: the signature is not good: ${answer}" >&2
        exit 1
    fi
    (cd "${WORK}" && rpm2cpio "${file}" | cpio -idm --quiet)
done < "${WORK}/addresses.txt"

say "Putting it in its own folder"
install -d -m 0755 "${HOME_OF_IT}/lib" "${HOME_OF_IT}/licenses"
install -m 0755 "${WORK}/usr/bin/ffmpeg" "${HOME_OF_IT}/ffmpeg"
cp -a "${WORK}"/usr/lib64/lib*.so.* "${HOME_OF_IT}/lib/"
cp -a "${WORK}"/usr/share/licenses/. "${HOME_OF_IT}/licenses/"
sed 's/^/built from: /' "${WORK}/addresses.txt" > "${HOME_OF_IT}/where-from.txt"

# It leans on some ordinary Fedora libraries that the full ffmpeg does not need.
# Ask which are missing, and install the packages that hold them.
missing() { LD_LIBRARY_PATH="${HOME_OF_IT}/lib" ldd "${HOME_OF_IT}/ffmpeg" "${HOME_OF_IT}"/lib/lib*.so.* | awk '/not found/ { print $1 }' | sort -u; }
mapfile -t AQ_MISSING < <(missing)
if [ "${#AQ_MISSING[@]}" -gt 0 ]; then
    echo "  still needs: ${AQ_MISSING[*]}"
    aq_dnf install --exclude="$(IFS=,; echo "${AQ_PARTS[*]}")" "${AQ_MISSING[@]/%/()(64bit)}"
fi
if [ -z "$(missing)" ]; then ok "every library it needs is here"; else bad "still missing: $(missing | tr '\n' ' ')"; fi
rm -rf "${WORK}"

say "Asking both ffmpegs what they can do"
"${RUN_IT}" -hide_banner -encoders > /tmp/aq-prores.txt 2> /dev/null || true
"${RUN_IT}" -hide_banner -decoders >> /tmp/aq-prores.txt 2> /dev/null || true
if [ "$(grep -c ' prores_v4l2m2m ' /tmp/aq-prores.txt)" -eq 2 ]; then
    ok "Aurora's ffmpeg can make and open ProRes with the engine"
else
    bad "Aurora's ffmpeg has no prores_v4l2m2m, so it cannot use the engine"
fi
rm -f /tmp/aq-prores.txt
# The full one must still be the one everybody gets.
ffmpeg -hide_banner -encoders > /tmp/aq-full.txt 2> /dev/null || true
for enc in libx264 libx265 prores_ks; do
    if grep " ${enc} " /tmp/aq-full.txt > /dev/null; then ok "the ordinary ffmpeg still makes ${enc}"; else bad "the ordinary ffmpeg lost ${enc}"; fi
done
rm -f /tmp/aq-full.txt

say "aquarius-prores"
# There is no ProRes engine here, so this tries the other half: it must notice,
# say so, and use the processor.
python3 -B /ctx/tests/test-prores.py
aq_finish "Apple's ProRes engine"
