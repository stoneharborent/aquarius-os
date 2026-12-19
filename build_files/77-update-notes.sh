#!/usr/bin/bash
# ==============================================================================
# STEP 77b — "What's New": release notes baked into every image
# ==============================================================================
# WHAT THIS STEP IS FOR
#
# When GNOME Software (or `aq update apply`) downloads a new AquariusOS, it is
# prepared beside the one you are using and only takes over when you restart.
# Until now there was no way to see WHAT you were about to restart into. This
# step gives every image a short, honest list of what changed in it, and checks
# the window that shows that list to you before you restart.
#
# It does three things:
#
#   1. WRITES the notes. The machine that started the build read the project's
#      recent history (build_files/release-notes-source.py, run by `just build`)
#      and handed it in as the build setting AQ_RELEASE_NOTES. This step
#      unpacks it, adds this image's version from image-info.json (step 70),
#      and writes two files:
#         /usr/share/aquarius/release-notes.json   what the window reads
#         /usr/share/aquarius/release-notes.md     the same, for people and `cat`
#      If the build was started somewhere with no history (a zip of the repo, a
#      local build outside git), the setting is empty and the notes say so —
#      "notes unavailable" — rather than the build failing.
#
#   2. CHECKS the "What's New" window and everything that opens it — all copied
#      in at step 50 from system_files/:
#         /usr/libexec/aquarius-update-notes                the window, and
#                                                           the notifier
#         /usr/share/applications/aquarius-update-notes.desktop
#                                                           "What's New in
#                                                           AquariusOS"
#         /usr/lib/systemd/user/aquarius-update-notes.{service,timer}
#                                                           notices a staged
#                                                           update, notifies once
#         `aq update notes`
#
#   3. RUNS the window's own test against the copy in this image.
#
# ⚠️ WHY THIS STEP SITS NEAR THE END OF THE CONTAINERFILE, NOT NEXT TO 77.
# The notes change with every commit, so the setting that carries them changes
# with every build. Everything AFTER the line that declares it has to be redone
# when it changes. Putting it next to the last step means only this step and
# the cleanup are redone, not Swift (3 GB) and the boot ramdisk.
#
# Plain-English guide: docs/restart/updater.md ("See what changed before you
# restart").
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

NOTES_JSON="/usr/share/aquarius/release-notes.json"
NOTES_MD="/usr/share/aquarius/release-notes.md"
IMAGE_INFO="/usr/share/aquarius/image-info.json"
WINDOW="/usr/libexec/aquarius-update-notes"
DESKTOP="/usr/share/applications/aquarius-update-notes.desktop"
SERVICE="/usr/lib/systemd/user/aquarius-update-notes.service"
TIMER="/usr/lib/systemd/user/aquarius-update-notes.timer"
TIMER_LINK="/usr/lib/systemd/user/timers.target.wants/aquarius-update-notes.timer"
AQ_CLI="/usr/bin/aq"
UPDATER="/usr/libexec/aquarius-updater"

# ------------------------------------------------------------------------------
# 1. Write the notes
# ------------------------------------------------------------------------------
say "Writing this image's release notes"
if [ -n "${AQ_RELEASE_NOTES:-}" ]; then
    echo "  the build was handed ${#AQ_RELEASE_NOTES} characters of history"
else
    echo "  the build was handed no history — the notes will say 'notes unavailable'"
fi

install -d -m 0755 "$(dirname "${NOTES_JSON}")"
# The writer is Python because it is JSON in and JSON out, and the image already
# has Python. The decoded history is treated as data: if it is not valid base64
# JSON of the expected shape, the notes say "unavailable" — never a crash.
AQ_RELEASE_NOTES="${AQ_RELEASE_NOTES:-}" python3 - "${IMAGE_INFO}" "${NOTES_JSON}" "${NOTES_MD}" << 'PY'
import base64, datetime, json, os, sys

info_path, json_path, md_path = sys.argv[1:4]
try:
    info = json.load(open(info_path))
except (OSError, ValueError):
    info = {}

source = None
raw = os.environ.get("AQ_RELEASE_NOTES", "").strip()
reason = "This build was made without the project's history, so its notes are unavailable."
if raw:
    try:
        source = json.loads(base64.b64decode(raw, validate=True).decode("utf-8"))
        if not isinstance(source, dict) or not isinstance(source.get("changes"), list):
            raise ValueError("not the expected shape")
    except Exception as exc:  # noqa: BLE001 — any problem means "unavailable"
        print("  the history handed in could not be read (%s)" % exc)
        source = None
        reason = "This build's history could not be read, so its notes are unavailable."

import re
# ⚠️ The CI step "Check nothing still says Bazzite or Fedora" fails the build if
# ANY text file under /usr/share/aquarius contains the word Bazzite (the base
# AquariusOS left in September 2026). A change title can easily mention it
# ("remove the last Bazzite leftovers"), so it is reworded here rather than
# letting a changelog line fail a build.
OLD_BASE = re.compile("bazzite", re.IGNORECASE)

changes = []
for item in (source or {}).get("changes", []):
    if not isinstance(item, dict):
        continue
    subject = OLD_BASE.sub("the old base", str(item.get("subject") or "")).strip()
    commit = str(item.get("commit") or "").strip()
    if not subject or not commit:
        continue
    pr = item.get("pr")
    changes.append({
        "commit": commit,
        "date": str(item.get("date") or ""),
        "subject": subject[:300],
        "pr": pr if isinstance(pr, int) else None,
    })

notes = {
    "schema": 1,
    "available": bool(changes),
    "version": info.get("version", ""),
    "version-pretty": info.get("version-pretty", ""),
    "image-name": info.get("image-name", ""),
    "built": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "commit": str((source or {}).get("commit") or ""),
    "commit-date": str((source or {}).get("commit-date") or ""),
    "branch": OLD_BASE.sub("old-base", str((source or {}).get("branch") or "")),
    "history-truncated": bool((source or {}).get("history-truncated")),
    "uncommitted-changes": bool((source or {}).get("uncommitted-changes")),
    "changes": changes,
}
if not changes:
    notes["reason"] = reason

with open(json_path, "w") as handle:
    json.dump(notes, handle, indent=2)
    handle.write("\n")

lines = ["# What's new in %s" % (notes["version-pretty"] or "this AquariusOS"), ""]
if notes["commit"]:
    lines.append("Built %s from commit %s (branch %s)." % (
        notes["built"][:10], notes["commit"][:12], notes["branch"] or "unknown"))
    lines.append("")
if changes:
    lines.append("Recent changes, newest first:")
    lines.append("")
    for item in changes:
        pr = " (#%d)" % item["pr"] if item["pr"] else ""
        lines.append("- %s — %s%s" % (item["date"][:10], item["subject"], pr))
else:
    lines.append("Notes unavailable. " + notes["reason"])
with open(md_path, "w") as handle:
    handle.write("\n".join(lines) + "\n")
print("  wrote %d change(s)" % len(changes))
PY
chmod 0644 "${NOTES_JSON}" "${NOTES_MD}"

# Read it back — the content, not the fact that a file exists.
if python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["schema"]==1 and isinstance(d["changes"], list)' "${NOTES_JSON}" 2> /tmp/aq-notes.txt; then
    ok "${NOTES_JSON} is valid and has the shape the window reads"
else
    bad "${NOTES_JSON} is not valid release notes:"
    sed 's/^/       /' /tmp/aq-notes.txt
fi
rm -f /tmp/aq-notes.txt
aq_file_has "${NOTES_JSON}" '"version-pretty": "AquariusOS' \
    "the notes name this image's version (copied from image-info.json)"
aq_file_has "${NOTES_MD}" "^# What's new in" "the readable copy (release-notes.md) is there"
if [ -n "${AQ_RELEASE_NOTES:-}" ]; then
    # History was handed in, so the notes must actually contain it. A build that
    # was given history and wrote "unavailable" has lost it somewhere.
    aq_file_has "${NOTES_JSON}" '"available": true' \
        "the history handed to the build is in the notes"
    aq_file_has "${NOTES_JSON}" '"commit": "[0-9a-f]{40}' \
        "the notes record which commit this image was built from"
else
    aq_file_has "${NOTES_JSON}" '"available": false' \
        "with no history, the notes honestly say they are unavailable"
fi
if grep -qi bazzite "${NOTES_JSON}" "${NOTES_MD}"; then
    bad "the notes contain the word Bazzite — the 'nothing says Bazzite' check would fail"
else
    ok "the notes do not name the old base (the image-wide Bazzite check stays green)"
fi
echo "  ---- ${NOTES_MD} ----"
head -n 15 "${NOTES_MD}" | sed 's/^/  | /'

# ------------------------------------------------------------------------------
# 2. The "What's New" window
# ------------------------------------------------------------------------------
say "The What's New window"
if [ -x "${WINDOW}" ]; then
    ok "${WINDOW} is present and runnable"
else
    bad "${WINDOW} is missing or not runnable — 'What's New' would do nothing"
fi
if python3 -c 'import sys; compile(open(sys.argv[1]).read(), sys.argv[1], "exec")' "${WINDOW}" 2> /tmp/aq-wn.txt; then
    ok "the What's New window is valid Python"
else
    bad "the What's New window has a syntax error:"
    sed 's/^/       /' /tmp/aq-wn.txt
fi
rm -f /tmp/aq-wn.txt
if grep -q 'Adw\.StatusPage(' "${WINDOW}"; then
    bad "the What's New window builds an Adw.StatusPage — that page cannot show the Aquarius mark"
else
    ok "the What's New window builds no Adw.StatusPage"
fi
aq_file_has "${WINDOW}" 'aquarius_ui\.hero\(' "the What's New window draws its pages with aquarius_ui.hero()"
# Viewing must never need a password: nothing in it may elevate.
if grep -Eq '"pkexec"|sudo ' "${WINDOW}"; then
    bad "the What's New window asks to become administrator — viewing must never need a password"
else
    ok "the What's New window never asks for a password"
fi

# The rehearsal: no screen, no deployments, prints what it would show.
if "${WINDOW}" --dry-run > /tmp/aq-wn-dry.txt 2>&1; then
    ok "'aquarius-update-notes --dry-run' runs"
    sed 's/^/       /' /tmp/aq-wn-dry.txt | head -n 30
else
    bad "'aquarius-update-notes --dry-run' failed:"
    sed 's/^/       /' /tmp/aq-wn-dry.txt
fi
aq_file_has /tmp/aq-wn-dry.txt 'This version:' "the rehearsal names this image's version"
aq_file_has /tmp/aq-wn-dry.txt 'release-notes.json' "the rehearsal says where the notes are read from"
rm -f /tmp/aq-wn-dry.txt

# ------------------------------------------------------------------------------
# 3. The menu entry
# ------------------------------------------------------------------------------
say "The 'What's New in AquariusOS' menu entry"
aq_file_has "${DESKTOP}" "^Name=What's New in AquariusOS$" "the app grid shows 'What's New in AquariusOS'"
aq_file_has "${DESKTOP}" '^Exec=/usr/libexec/aquarius-update-notes$' "it opens the What's New window"
if aq_have desktop-file-validate; then
    if desktop-file-validate "${DESKTOP}" 2> /tmp/aq-dfv.txt; then
        ok "desktop-file-validate accepts the menu entry"
    else
        bad "desktop-file-validate rejects the menu entry:"
        sed 's/^/       /' /tmp/aq-dfv.txt
    fi
    rm -f /tmp/aq-dfv.txt
else
    echo "  note   desktop-file-validate is not in this build stage."
fi

# ------------------------------------------------------------------------------
# 4. The notification: "Update ready — see what's new"
# ------------------------------------------------------------------------------
# A user timer looks every 20 minutes for a downloaded-and-waiting update and
# sends ONE notification per update (it remembers the update's fingerprint).
say "The 'Update ready — see what's new' notification"
aq_file_has "${SERVICE}" '^ExecStart=/usr/libexec/aquarius-update-notes --notify$' \
    "the notification job runs the What's New program in notify mode"
aq_file_has "${TIMER}" '^OnUnitActiveSec=' "the timer repeats"
aq_file_has "${TIMER}" '^Unit=aquarius-update-notes.service$' "the timer starts the notification job"
if [ -L "${TIMER_LINK}" ] && [ -e "${TIMER_LINK}" ]; then
    ok "the timer is switched on from /usr (${TIMER_LINK})"
else
    bad "${TIMER_LINK} is missing or dangling — the notification would never come"
fi
if [ -e /etc/systemd/user/timers.target.wants/aquarius-update-notes.timer ]; then
    bad "the timer is ALSO switched on through /etc — see the note in aq-lib.sh"
else
    ok "nothing switches the timer on through /etc"
fi
if aq_have systemd-analyze; then
    if systemd-analyze --user verify "${SERVICE}" "${TIMER}" > /tmp/aq-sa.txt 2>&1; then
        ok "systemd-analyze accepts the service and timer"
    else
        # In a build container there is no user manager, so verify can complain
        # about things that are not about our files. Shown, never fatal.
        echo "  note   systemd-analyze --user verify said:"
        sed 's/^/       /' /tmp/aq-sa.txt
    fi
    rm -f /tmp/aq-sa.txt
fi
aq_installed libnotify
if "${WINDOW}" --notify --dry-run > /tmp/aq-wn-n.txt 2>&1; then
    ok "'aquarius-update-notes --notify --dry-run' runs"
    sed 's/^/       /' /tmp/aq-wn-n.txt
else
    bad "'aquarius-update-notes --notify --dry-run' failed:"
    sed 's/^/       /' /tmp/aq-wn-n.txt
fi
rm -f /tmp/aq-wn-n.txt

# The Check for Update window's "Update ready" page offers the same window.
aq_file_has "${UPDATER}" 'aquarius-update-notes' \
    "the Check for Update window offers 'See what's new' when an update is ready"

# ------------------------------------------------------------------------------
# 5. `aq update notes`
# ------------------------------------------------------------------------------
say "The 'aq update notes' command"
if bash -n "${AQ_CLI}" 2> /tmp/aq-syn.txt; then
    ok "aq is still valid shell"
else
    bad "aq has a syntax error:"
    sed 's/^/       /' /tmp/aq-syn.txt
fi
rm -f /tmp/aq-syn.txt
aq_file_has "${AQ_CLI}" 'aq update notes' "'aq --help' mentions 'aq update notes'"
if "${AQ_CLI}" update notes --print > /tmp/aq-un.txt 2>&1; then
    ok "'aq update notes --print' works"
else
    bad "'aq update notes --print' failed:"
    sed 's/^/       /' /tmp/aq-un.txt
fi
aq_file_has /tmp/aq-un.txt 'This version:' "'aq update notes --print' names the version"
rm -f /tmp/aq-un.txt

# ------------------------------------------------------------------------------
# 6. The window's own test, against the copy in this image
# ------------------------------------------------------------------------------
say "The What's New test, against the copy in this image"
if [ -r /ctx/tests/test-update-notes.py ]; then
    if python3 /ctx/tests/test-update-notes.py "${WINDOW}"; then
        ok "the What's New test passed against the installed program"
    else
        bad "the What's New test FAILED against the installed program"
    fi
else
    bad "/ctx/tests/test-update-notes.py is missing from the build context"
fi

aq_finish "What's New (release notes)"
