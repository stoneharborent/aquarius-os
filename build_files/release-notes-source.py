#!/usr/bin/env python3
# =============================================================================
# release-notes-source.py — "what changed recently?", read from git history
# =============================================================================
# PLAIN ENGLISH
#
# Every AquariusOS image carries a short list of what changed in it, so the
# "What's New" window can show it to you BEFORE you restart into it. That list
# has to come from somewhere, and the honest source is the project's own
# history: every change that reaches the main line arrives as a pull request
# with a human title ("Quick Look with Sushi", "Fix Wi-Fi on the X20", ...).
#
# This small program runs on the machine that STARTS the build (GitHub's build
# machine, or your own computer when you type `just build`), NOT inside the
# image. It reads the last ~40 changes on the main line of history and prints
# them as one line of text the build can carry inside (base64 of a JSON
# document). The build step build_files/77-update-notes.sh unpacks it into
# /usr/share/aquarius/release-notes.json.
#
# ⚠️ IT NEVER STOPS A BUILD. No git, no history, a downloaded zip of the repo,
# a "shallow" copy with only one commit in it — in every one of those cases it
# prints NOTHING and exits 0, and the build step writes a notes file that says
# "notes unavailable" instead. A build must never fail because of a missing
# changelog.
#
# HOW IT CHOOSES "THE CHANGES"
#   git log --first-parent  — only the main line. A pull request that had twenty
#                             small "fix typo" commits shows up ONCE, as the
#                             merge, which is the level a person cares about.
#   For a merge commit ("Merge pull request #45 from owner/branch") the useful
#   words are the pull request's TITLE, which GitHub writes on the line after.
#   That title is what is shown, and #45 is kept as the PR number.
#   A squash-merge ("Quick Look with Sushi (#45)") keeps its title and the 45.
#
# USAGE
#   python3 build_files/release-notes-source.py            print base64 (or nothing)
#   python3 build_files/release-notes-source.py --json     print the JSON itself
#   python3 build_files/release-notes-source.py --max 40   how many changes (default 40)
# =============================================================================

import base64
import json
import os
import re
import subprocess
import sys

MAX_DEFAULT = 40

# Separators that cannot appear in a commit message: ASCII unit (\x1f) and
# record (\x1e) separators.
FIELD = "\x1f"
RECORD = "\x1e"
LOG_FORMAT = "%H" + FIELD + "%cI" + FIELD + "%s" + FIELD + "%b" + RECORD

MERGE_PR = re.compile(r"^Merge pull request #(\d+) from (\S+)")
SQUASH_PR = re.compile(r"\s*\(#(\d+)\)\s*$")


def entry_from(sha, date, subject, body):
    """Turn one commit into one notes entry. Pure — the tests call it directly.

    {"commit": full sha, "date": ISO date, "subject": human title, "pr": int or None}
    """
    subject = (subject or "").strip()
    body = body or ""
    pr = None
    match = MERGE_PR.match(subject)
    if match:
        pr = int(match.group(1))
        # GitHub puts the pull request's title on the first non-empty body line.
        title = ""
        for line in body.splitlines():
            if line.strip():
                title = line.strip()
                break
        if title:
            subject = title
        else:
            subject = "Changes from %s" % match.group(2).split("/", 1)[-1]
    else:
        match = SQUASH_PR.search(subject)
        if match:
            pr = int(match.group(1))
            subject = subject[: match.start()].rstrip()
    return {"commit": sha.strip(), "date": date.strip(), "subject": subject, "pr": pr}


def parse_log(text):
    """Parse the output of `git log --format=LOG_FORMAT` into entries."""
    entries = []
    for record in (text or "").split(RECORD):
        record = record.strip("\n")
        if not record.strip():
            continue
        parts = record.split(FIELD)
        if len(parts) < 3:
            continue
        sha, date, subject = parts[0], parts[1], parts[2]
        body = parts[3] if len(parts) > 3 else ""
        if not re.fullmatch(r"[0-9a-f]{40,64}", sha.strip()):
            continue
        entries.append(entry_from(sha, date, subject, body))
    return entries


def _git(args):
    try:
        proc = subprocess.run(
            ["git"] + args, capture_output=True, text=True, errors="replace", timeout=60
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if proc.returncode != 0:
        return None
    return proc.stdout


def collect(max_entries=MAX_DEFAULT):
    """Everything the image needs to know about where it came from, or None."""
    head = _git(["rev-parse", "HEAD"])
    if not head:
        return None
    head = head.strip()
    log = _git(["log", "--first-parent", "-n", str(max_entries), "--format=" + LOG_FORMAT, "HEAD"])
    if log is None:
        return None
    entries = parse_log(log)
    if not entries:
        return None

    # The branch: GitHub tells us directly; on your own computer, ask git.
    branch = os.environ.get("GITHUB_REF_NAME") or ""
    if not branch:
        branch = (_git(["rev-parse", "--abbrev-ref", "HEAD"]) or "").strip()
    shallow = (_git(["rev-parse", "--is-shallow-repository"]) or "").strip() == "true"
    dirty = bool((_git(["status", "--porcelain", "--untracked-files=no"]) or "").strip())

    return {
        "commit": head,
        "branch": branch,
        "commit-date": entries[0]["date"] if entries[0]["commit"] == head else "",
        # True when the history ran out before max_entries — a shallow checkout,
        # or simply a young repository. The window says "and earlier changes".
        "history-truncated": shallow and len(entries) < max_entries,
        # A local build with edits not yet committed: the notes describe the
        # last commit, not those edits. Said honestly in the window.
        "uncommitted-changes": dirty,
        "changes": entries,
    }


def main(argv):
    max_entries = MAX_DEFAULT
    as_json = False
    args = list(argv[1:])
    while args:
        arg = args.pop(0)
        if arg == "--json":
            as_json = True
        elif arg == "--max" and args:
            try:
                max_entries = max(1, int(args.pop(0)))
            except ValueError:
                pass
        elif arg in ("-h", "--help"):
            print(__doc__ or "release-notes-source.py [--json] [--max N]")
            return 0
    try:
        data = collect(max_entries)
    except Exception as exc:  # never stop a build over a changelog
        print("release-notes-source: %s — no notes this build" % exc, file=sys.stderr)
        data = None
    if data is None:
        print("release-notes-source: no git history here — this build's notes "
              "will say 'notes unavailable'", file=sys.stderr)
        return 0
    text = json.dumps(data, separators=(",", ":"), ensure_ascii=True)
    if as_json:
        print(json.dumps(data, indent=2))
    else:
        print(base64.b64encode(text.encode("ascii")).decode("ascii"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
