#!/bin/bash
# Downloads Scion, the Mac apps and two Mac command-line programs into $1.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; T="$1"; V=0.6.3; DL="$(mktemp -d)"
mkdir -p "$T/apps" "$T/cli" "$T/scion"
curl -fsSL --retry 3 "https://github.com/inigo99/scion/releases/download/v$V/scion-$V-linux-aarch64.tar.xz" | tar -xJ -C "$T/scion" --strip-components=1 || exit 1
sha256sum "$T/scion/scion"
grep -v '^#' "$HERE/apps.txt" | while IFS='|' read -r name from match; do
  url="$from"
  if [[ "$from" != http* ]]; then
    url="$(curl -fsSL -H "Authorization: Bearer $GH_TOKEN" "https://api.github.com/repos/$from/releases/latest" \
      | jq -r --arg m "$match" '[.assets[]|select(.name|test($m))][0].browser_download_url // empty')"
  fi
  [ -n "$url" ] || { echo "FETCH $name: nothing found"; continue; }
  f="$DL/$name.${url##*.}"
  curl -fsSL --retry 3 -o "$f" "$url" || { echo "FETCH $name: download failed ($url)"; continue; }
  echo "FETCH $name: ${url##*/} $(stat -c %s "$f")"
  mkdir -p "$T/apps/$name"
  case "$f" in *.zip) unzip -oq "$f" -d "$T/apps/$name" -x "__MACOSX/*";; *) 7zz x -y -snld -o"$T/apps/$name" "$f" > "$DL/$name.log" 2>&1 || tail -n 4 "$DL/$name.log";; esac
  app="$(find "$T/apps/$name" -maxdepth 3 -name '*.app' -type d -not -path '*/.*' | head -n 1)"
  [ -n "$app" ] || { echo "FETCH $name: no app inside"; continue; }
  chmod -R u+rwX "$app"; chmod +x "$app"/Contents/MacOS/* 2>/dev/null
  echo "$app" | sed "s|^$T/||" > "$T/apps/$name.path"
  exe="$(find "$app/Contents/MacOS" -type f | head -n 1)"
  echo "   $(file -b "$exe" | head -c 160 | tr '\n' ' ')"
done
for p in @esbuild/darwin-arm64 @biomejs/cli-darwin-arm64; do
  u="$(curl -fsSL "https://registry.npmjs.org/$p/latest" | jq -r .dist.tarball)"
  d="$T/cli/$(echo "$p" | tr -d @ | tr / -)"; mkdir -p "$d"; curl -fsSL "$u" | tar -xz -C "$d" --strip-components=1
done
