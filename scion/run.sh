#!/bin/bash
# Runs the tests in $1. LIST: which apps. WAIT: seconds before an app reports.
# Works the same on the plain computer and inside the virtual Mac-like one.
T="$1"; S="$T/scion/${ENGINE:-scion}"; O="$T/${OUT:-out}"; WAIT="${WAIT:-20}"; LIMIT="${LIMIT:-150}"; SCALE="${SCALE:-1}"
mkdir -p "$O"; export HOME="$T/home" XDG_RUNTIME_DIR="$T/run" LIBGL_ALWAYS_SOFTWARE=1; mkdir -p "$HOME" "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
say() { echo "RESULT|$1|$2|$3"; }
short() { tr -d '\r' | tr '\n|' ' /' | head -c "${1:-420}"; }
echo "INFO kernel $(uname -r), page size $(getconf PAGESIZE)"
one() { # name, expected text, command...
  local n="$1" want="$2" r; shift 2
  timeout "$LIMIT" "$@" > "$O/$n.log" 2>&1 < /dev/null; r=$?
  if grep -q -- "$want" "$O/$n.log"; then say "$n" OK "exit $r; $(tail -n 2 "$O/$n.log" | short 200)"
  else say "$n" FAIL "exit $r; $(tail -n 6 "$O/$n.log" | short)"; fi
}
one doctor . "$S" doctor
cat "$O/doctor.log"
one speed-linux DONE "$T/speed-linux" "$SCALE"; grep SPEED "$O/speed-linux.log" | sed 's/^/LINUX /'
one speed-mac DONE "$S" "$T/speed-mac" "$SCALE"; grep -E 'SPEED|HELLO|CAUGHT|INTERRUPTED' "$O/speed-mac.log" | sed 's/^/MAC   /'
echo 'const a = 1 + 2; console.log(`x${a}`)' > "$T/t.js"
one esbuild console.log "$S" "$T/cli/esbuild-darwin-arm64/bin/esbuild" "$T/t.js" --minify
one biome ersion "$S" "$T/cli/biomejs-cli-darwin-arm64/biome" --version
Xvfb :99 -screen 0 1440x900x24 > "$O/xvfb.log" 2>&1 & XV=$!
export DISPLAY=:99; sleep "${XWAIT:-3}"
eval "$(dbus-launch --sh-syntax)"
for name in ${LIST:-$(ls "$T/apps" | sed -n 's/\.path$//p')}; do
  [ -f "$T/apps/$name.path" ] || { say "app-$name" SKIP "not downloaded"; continue; }
  app="$T/$(cat "$T/apps/$name.path")"
  t0=$SECONDS
  [ -z "${ENGINE:-}" ] || export SCION_PLUGINS="$T/scion/additions.dylib"
  SCION_TEST_GUI="$WAIT" timeout -k 5 "$LIMIT" "$S" "$app" > "$O/app-$name.log" 2>&1 < /dev/null & p=$!
  # a picture shortly before the app reports
  ( sleep $((WAIT * 3 / 4)); import -window root "$O/app-$name.png" 2>/dev/null ) &
  wait $p; r=$?
  line="$(grep -a 'APP OK' "$O/app-$name.log" | tail -n 1 | short 300)"
  grep -aE 'missing function|\[tolerant\]' "$O/app-$name.log" | sort | uniq -c | sort -rn | head -n 400 > "$O/gaps-$name.txt"
  if [ -n "$line" ]; then say "app-$name" OK "$((SECONDS-t0)) s; $line"
  else say "app-$name" FAIL "exit $r after $((SECONDS-t0)) s; $(tail -n 5 "$O/app-$name.log" | short)"
    # which parts of macOS the app asks for and Scion does not have
    SCION_TRACE=1 SCION_TEST_GUI=5 timeout -k 5 30 "$S" "$app" < /dev/null 2>&1 | tail -c 60000000 > "$O/trace.tmp"
    grep -a 'unimplemented import' "$O/trace.tmp" | sort -u > "$O/missing-$name.txt"; tail -n 25 "$O/trace.tmp" | cut -c1-300 > "$O/end-$name.txt"; : > "$O/trace.tmp"
    echo "MISSING $name: $(wc -l < "$O/missing-$name.txt") $(sed 's/.*import: //' "$O/missing-$name.txt" | head -n 12 | tr '\n' ' ')"
  fi
done
kill $XV $DBUS_SESSION_BUS_PID 2>/dev/null
echo "ALL TESTS RAN"
