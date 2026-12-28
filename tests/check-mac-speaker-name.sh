#!/usr/bin/bash
# ==============================================================================
# Do the speakers have a name a person can read, in Game Mode too?
# ==============================================================================
# Starts a PipeWire of its own, with this image's settings but no sound card,
# and gives it a sink with the name Aurora's speaker protection uses. Then it
# reads back what Steam can read. Called by check-mac-image.sh.
#
# Prints one line. Ends with 0 if the name is right.
# ==============================================================================
set -euo pipefail

work="$(mktemp -d)"
pids=()
tidy() {
    if [ "${#pids[@]}" -gt 0 ]; then kill "${pids[@]}" 2> /dev/null || true; fi
    wait 2> /dev/null || true
    rm -rf "${work}"
}
trap tidy EXIT
export XDG_RUNTIME_DIR="${work}" HOME="${work}" PIPEWIRE_RUNTIME_DIR="${work}"
unset PIPEWIRE_REMOTE

pipewire > "${work}/pipewire.log" 2>&1 &
pids+=("$!")
for _ in $(seq 50); do [ -S "${work}/pipewire-0" ] && break; sleep 0.1; done

# The speakers as Aurora makes them, the stream behind them, and a sink that is
# none of our business.
pw-loopback \
    --capture-props='{ node.name = "sgv2.voicing.j700" node.description = "MacBook Neo Speakers" media.class = "Audio/Sink" }' \
    --playback-props='{ node.name = "sgv2.voicing.j700.out" node.autoconnect = false }' > "${work}/speakers.log" 2>&1 &
pids+=("$!")
pw-loopback \
    --capture-props='{ node.name = "someone.elses" media.class = "Audio/Sink" }' \
    --playback-props='{ node.name = "someone.elses.out" node.autoconnect = false }' > "${work}/other.log" 2>&1 &
pids+=("$!")

for _ in $(seq 50); do
    pw-dump > "${work}/dump.json" 2> /dev/null || true
    if grep -q '"someone.elses.out"' "${work}/dump.json" && grep -q '"sgv2.voicing.j700.out"' "${work}/dump.json"; then break; fi
    sleep 0.1
done

python3 -I - "${work}/dump.json" << 'EOF'
import json
import sys

try:
    with open(sys.argv[1]) as f:
        found = json.load(f)
except ValueError:
    sys.exit("PipeWire did not start")
nodes = {}
for thing in found:
    props = (thing.get("info") or {}).get("props") or {}
    if "node.name" in props:
        nodes[props["node.name"]] = props
speakers = nodes.get("sgv2.voicing.j700")
if speakers is None:
    sys.exit("the pretend speakers did not appear")
if speakers.get("node.nick") != "Speakers":
    sys.exit(f"the speakers' short name is {speakers.get('node.nick')!r}")
if speakers.get("node.description") != "MacBook Neo Speakers":
    sys.exit(f"the desktop's name changed to {speakers.get('node.description')!r}")
for name in ("sgv2.voicing.j700.out", "someone.elses", "someone.elses.out"):
    if name not in nodes:
        sys.exit(f"{name} did not appear")
    if nodes[name].get("node.nick") == "Speakers":
        sys.exit(f"{name} is called Speakers too")
print("Speakers")
EOF
