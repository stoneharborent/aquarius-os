#!/usr/bin/bash
# ==============================================================================
# STEP 85 — Pro media and colour: proven, not assumed  (2026-12-18)
# ==============================================================================
# WHAT THIS STEP IS FOR, IN PLAIN ENGLISH
#
# Royce shoots on a Nikon ZR (N-RAW, ProRes RAW, H.265) and a RED Komodo-X
# (R3D), edits in DaVinci Resolve, and grades on a calibrated monitor. He
# approved three things on 2026-12-18, and this step is where all three are
# CHECKED in the finished image:
#
#   A. THE PRO CODECS ARE REALLY THERE. Step 2 (20-hardware-media.sh) installs
#      RPM Fusion's full ffmpeg, GStreamer's libav plug-in and the hardware
#      video drivers. This step asks the finished image's own ffmpeg and
#      GStreamer what they can do, and fails the build unless every format on
#      the list below is in their answer. It also runs `aq codecs`, the
#      plain-English report, to prove it finishes without crashing on a
#      machine with no graphics card at all (which is what a build is).
#
#   B. PICTURES OF RED CLIPS IN FILES. ffmpeg cannot read RED's .R3D format,
#      and RED's own reader (REDline) may not be shipped by anybody but RED.
#      So the image carries: a NAME for the file type, a thumbnail entry, the
#      picture maker (/usr/libexec/aquarius-r3d-thumbnailer) and `aq red`,
#      which helps a person install REDline in their own home folder. This
#      step reads all of it back and runs the picture maker's own test
#      (tests/test-r3d-thumbnailer.py) against the copy in the image.
#
#   C. COLOUR-MANAGED SCREENS. GNOME loads a per-screen ICC colour profile at
#      every login through a service called colord. This step installs colord,
#      its extra standard profiles and ArgyllCMS (the tools calibrators use),
#      checks that colord can be started, and tests `aq colour`.
#
# Everything here is plain files from system_files/ (copied in at step 50)
# plus a few Fedora packages. Nothing is enabled through /etc, nothing runs at
# boot, and no file is per-image: the AMD, NVIDIA and handheld images get the
# same — NVENC simply answers "no" on a machine without an NVIDIA card.
#
# Guides: docs/restart/pro-media.md (A and B) and docs/restart/colour.md (C).
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

# ==============================================================================
# C (first, because it installs things). Colour management packages
# ==============================================================================
#   colord                  the service that knows every screen and its profile.
#                           GNOME already pulls it in; named here so that a
#                           future GNOME that stops doing so cannot drop it.
#   colord-extra-profiles   the standard reference profiles (Rec.709, DCI-P3,
#                           Adobe RGB…) that calibration tools compare against.
#   argyllcms               the measuring engine every Linux calibrator uses —
#                           DisplayCAL is a window on top of it. Also brings the
#                           rules that let a calibrator puck be used without
#                           being an administrator.
#   gnome-color-manager     a profile viewer. Only if Fedora 45 still packages
#                           it: GNOME has been folding its parts into Settings,
#                           so its absence is reported, not fatal.
say "Colour management: colord, reference profiles, ArgyllCMS"
aq_dnf install colord colord-extra-profiles argyllcms

if "${AQ_DNF}" -q info gnome-color-manager > /dev/null 2>&1; then
    aq_dnf install gnome-color-manager
    AQ_HAVE_GCM=1
else
    echo "  (for information) gnome-color-manager is not packaged in this Fedora — skipped."
    echo "  Settings → Color does the same job; nothing is lost."
    AQ_HAVE_GCM=0
fi

# ==============================================================================
# A. The pro codecs — asked of the finished ffmpeg and GStreamer
# ==============================================================================
# Why ask the program rather than the package list: Fedora's stripped
# "ffmpeg-free" and RPM Fusion's full "ffmpeg" share a command name and a
# version number and differ only in what they can do. Only the answer to
# "what can you do" tells them apart. (Step 2 checks the consumer codecs —
# x264, x265, AAC; this is the professional list.)
#
# The NVENC encoders are compiled into RPM Fusion's ffmpeg whatever graphics
# card the machine has; they load NVIDIA's driver only when used. So their
# PRESENCE is checked here, on every image. Whether they WORK needs the card,
# and that is `aq codecs` on the real machine.
say "A. Pro codecs: what the finished ffmpeg can open and make"
if aq_have ffmpeg; then
    ffmpeg -hide_banner -decoders > /tmp/aq-pro-dec.txt 2> /dev/null || true
    ffmpeg -hide_banner -encoders > /tmp/aq-pro-enc.txt 2> /dev/null || true
    # The codec's name is the second column of each line.
    in_list() { awk -v n="$2" '$2 == n { f = 1 } END { exit !f }' "$1"; }

    for dec in prores dnxhd hevc h264; do
        if in_list /tmp/aq-pro-dec.txt "${dec}"; then
            ok "ffmpeg can open ${dec}"
        else
            bad "ffmpeg cannot open ${dec} — camera or editor files would not open"
        fi
    done
    if in_list /tmp/aq-pro-dec.txt libdav1d || in_list /tmp/aq-pro-dec.txt av1; then
        ok "ffmpeg can open AV1"
    else
        bad "ffmpeg cannot open AV1 (neither libdav1d nor its own av1 decoder)"
    fi
    # The NVENC and VA-API encoders belong to NVIDIA, AMD and Intel cards. A Mac
    # has none of those, so the Mac image is not asked for them.
    AQ_ENCODERS=(prores_ks dnxhd hevc_nvenc h264_nvenc av1_nvenc hevc_vaapi h264_vaapi)
    if aq_on_arm; then AQ_ENCODERS=(prores_ks dnxhd); fi
    for enc in "${AQ_ENCODERS[@]}"; do
        if in_list /tmp/aq-pro-enc.txt "${enc}"; then
            ok "ffmpeg can make ${enc}"
        else
            bad "ffmpeg has no ${enc} encoder — this is not RPM Fusion's full ffmpeg, or it was built without it"
        fi
    done
    # ProRes RAW arrived in ffmpeg 8. Information only: Resolve reads it
    # either way, so its absence must not stop a build.
    if in_list /tmp/aq-pro-dec.txt prores_raw; then
        echo "  (for information) this ffmpeg can also open ProRes RAW"
    else
        echo "  (for information) this ffmpeg cannot open ProRes RAW (needs ffmpeg 8+); Resolve still can"
    fi
    rm -f /tmp/aq-pro-dec.txt /tmp/aq-pro-enc.txt
else
    bad "ffmpeg is not on the path at all"
fi

# GStreamer is what GNOME's own apps use (the video player, Quick Look, the
# file manager's video pictures). Its ProRes reader comes from the libav
# plug-in installed in step 2.
say "A. Pro codecs: GStreamer can open ProRes"
if aq_have gst-inspect-1.0; then
    if gst-inspect-1.0 avdec_prores > /dev/null 2>&1; then
        ok "GStreamer has avdec_prores — ProRes plays in GNOME's own apps and Quick Look"
    else
        bad "gst-inspect-1.0 has no avdec_prores — gstreamer1-plugin-libav is missing or broken"
    fi
else
    bad "gst-inspect-1.0 is missing — GStreamer's tools are not in the image"
fi

say "A. aq codecs — the plain-English report runs to the end"
for f in /usr/libexec/aquarius-codecs /usr/libexec/aquarius-red \
    /usr/libexec/aquarius-colour /usr/libexec/aquarius-r3d-thumbnailer; do
    if [ -x "${f}" ]; then ok "${f} is in place and runnable"; else bad "${f} is missing or not runnable"; fi
done
if aq_have timeout; then ok "timeout is available (aq codecs uses it so a stuck card cannot hang it)"; else bad "timeout is missing"; fi
# A build container has no graphics card, so every hardware line must say
# "no" — and the report must still finish and exit 0. That is the "never
# crashes" promise, tested in the worst case.
if /usr/bin/aq codecs > /tmp/aq-codecs.txt 2>&1; then
    ok "aq codecs finished (exit 0) with no graphics card present"
else
    bad "aq codecs exited with an error — it must always finish with a yes/no report"
fi
sed 's/^/    | /' /tmp/aq-codecs.txt
aq_file_has /tmp/aq-codecs.txt '^  yes  Apple ProRes' "aq codecs reports that ProRes opens"
aq_file_has /tmp/aq-codecs.txt 'NVIDIA NVENC H.265' "aq codecs reports on NVENC"
rm -f /tmp/aq-codecs.txt

# ==============================================================================
# B. RED clips: the file type, the picture maker, and aq red
# ==============================================================================
say "B. RED clips: a name for the .R3D file type"
R3D_XML=/usr/share/mime/packages/aquarius-r3d.xml
# If shared-mime-info ever names R3D itself, two definitions would fight over
# the same files. Stop and make a person choose, rather than ship a coin toss.
if grep -qi 'pattern="\*\.r3d"' /usr/share/mime/packages/freedesktop.org.xml 2> /dev/null; then
    bad "shared-mime-info now defines .R3D itself — retire ${R3D_XML} and point the thumbnailer at its type"
else
    ok "shared-mime-info has no R3D type of its own, so ours is the only one"
fi
aq_file_has "${R3D_XML}" 'type="video/x-red-r3d"' "our R3D type file is in place"
if grep -q '<sub-class-of' "${R3D_XML}" 2> /dev/null; then
    bad "${R3D_XML} claims R3D is a kind of ordinary video — players would try to PLAY it and fail"
else
    ok "R3D is not claimed to be playable video (Quick Look shows a picture, not an error)"
fi
if update-mime-database /usr/share/mime; then
    ok "the shared file-type list rebuilt"
else
    bad "the shared file-type list would NOT rebuild — this breaks EVERY file type on the machine"
fi
# The read-back that counts: what does the desktop's own library now call a
# file named like a Komodo-X clip, in capitals and not?
for name in A001_C003_0101XY_001.R3D a001_c003.r3d; do
    got="$(python3 -c 'import sys, gi; gi.require_version("Gio", "2.0"); from gi.repository import Gio; print(Gio.content_type_guess(sys.argv[1], None)[0])' "${name}" 2> /dev/null || true)"
    if [ "${got}" = "video/x-red-r3d" ]; then
        ok "${name} is a RED camera clip (video/x-red-r3d)"
    else
        bad "${name} is '${got:-nothing}', not video/x-red-r3d — Files would not ask for its picture"
    fi
done

say "B. RED clips: the picture maker"
THUMB_ENTRY=/usr/share/thumbnailers/aquarius-r3d.thumbnailer
aq_file_has "${THUMB_ENTRY}" '^\[Thumbnailer Entry\]' "the thumbnail entry is in place"
aq_file_has "${THUMB_ENTRY}" '^Exec=/usr/libexec/aquarius-r3d-thumbnailer -s %s %i %o$' \
    "the thumbnail entry runs our picture maker with size, input and output"
aq_file_has "${THUMB_ENTRY}" '^MimeType=video/x-red-r3d;$' "the thumbnail entry is for RED clips"
# The picture maker must live under /usr: GNOME's sealed box for thumbnail
# programs can see /usr and nothing else.
case "$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "${THUMB_ENTRY}")" in
    /usr/*) ok "the picture maker lives under /usr, which GNOME's thumbnail sandbox can see" ;;
    *) bad "the picture maker is outside /usr — GNOME's thumbnail sandbox could not run it" ;;
esac
# REDline must NOT be in the image — RED's licence. Refuse to publish one that has it.
# (Collected into a variable, not piped into grep — see aq_output_has in aq-lib.sh.)
red_found="$(find /usr /opt/ -xdev \( -name REDline -o -name 'libR3DSDK*' \) -print -quit 2> /dev/null || true)"
if [ -n "${red_found}" ]; then
    bad "${red_found}: a copy of RED's REDline or R3D SDK is in the image — RED's licence does not allow us to ship it"
else
    ok "no REDline or R3D SDK in the image (RED's licence; the person installs their own)"
fi
if [ -r /ctx/tests/test-r3d-thumbnailer.py ]; then
    if python3 -B /ctx/tests/test-r3d-thumbnailer.py /usr/libexec/aquarius-r3d-thumbnailer; then
        ok "the picture maker tries REDline, then a proxy, then gives up — in that order"
    else
        bad "tests/test-r3d-thumbnailer.py failed against the copy in the image (lines above)"
    fi
else
    bad "/ctx/tests/test-r3d-thumbnailer.py is missing — the lookup order would be unproven"
fi
if /usr/bin/aq red status > /tmp/aq-red.txt 2>&1; then
    ok "aq red status runs"
else
    bad "aq red status exited with an error"
fi
aq_file_has /tmp/aq-red.txt 'REDline: +not installed' "aq red status says REDline is not installed (true in a fresh image)"
aq_file_has /tmp/aq-red.txt 'Picture maker: +in place' "aq red status finds the picture maker"
rm -f /tmp/aq-red.txt

# ==============================================================================
# C. Colour: read back the packages, colord, colormgr and aq colour
# ==============================================================================
say "C. Colour management is really there"
aq_installed colord colord-extra-profiles argyllcms
if [ "${AQ_HAVE_GCM}" -eq 1 ]; then aq_installed gnome-color-manager; fi
if aq_have colormgr; then ok "colormgr (colord's command) is on the path"; else bad "colormgr is missing — 'aq colour import' could not add a profile"; fi
# colord starts on demand, when the desktop first asks it something — it has
# no "switched on" link to check. What has to exist is the service and the
# line that tells the system bus how to start it.
if [ -r /usr/lib/systemd/system/colord.service ]; then
    ok "colord.service is installed"
else
    bad "/usr/lib/systemd/system/colord.service is missing — no screen would get its profile"
fi
aq_file_has /usr/share/dbus-1/system-services/org.freedesktop.ColorManager.service \
    'SystemdService=colord.service' "the system bus starts colord the moment GNOME asks for it"
if aq_output_has '/dispcal$\|/argyll-dispcal$' rpm -ql argyllcms; then
    ok "ArgyllCMS's dispcal is installed (what DisplayCAL drives to calibrate)"
else
    bad "ArgyllCMS has no dispcal — calibrators would not work"
fi
if ls /usr/share/color/icc/colord/*.ic[cm] > /dev/null 2>&1; then
    ok "reference profiles: $(find /usr/share/color/icc/colord -name '*.ic[cm]' | wc -l) in /usr/share/color/icc/colord"
else
    bad "no reference profiles in /usr/share/color/icc/colord — colord-extra-profiles is empty or moved"
fi
if [ -r /ctx/tests/test-colour.py ]; then
    if python3 -B /ctx/tests/test-colour.py /usr/libexec/aquarius-colour; then
        ok "aq colour picks the right screen and resets only what a person added"
    else
        bad "tests/test-colour.py failed against the copy in the image (lines above)"
    fi
else
    bad "/ctx/tests/test-colour.py is missing"
fi
for spelling in colour color; do
    if aq_output_has 'aq colour import FILE.icc' /usr/bin/aq "${spelling}" --help; then
        ok "'aq ${spelling} --help' answers"
    else
        bad "'aq ${spelling} --help' does not answer"
    fi
done
if python3 -c 'import gi; gi.require_version("Gio","2.0"); from gi.repository import Gio, GLib' 2> /dev/null; then
    ok "Python can reach GLib and Gio (aq colour talks to colord through them)"
else
    bad "Python cannot import Gio — python3-gobject is missing and 'aq colour' cannot work"
fi

say "aq lists the new commands in its help"
for word in 'aq codecs' 'aq red setup' 'aq colour import'; do
    if aq_output_has "${word}" /usr/bin/aq --help; then
        ok "'aq --help' mentions '${word}'"
    else
        bad "'aq --help' does not mention '${word}'"
    fi
done

rm -rf /usr/libexec/__pycache__
aq_finish "Pro media and colour"
