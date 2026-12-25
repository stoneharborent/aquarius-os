#!/usr/bin/env bash
# ==============================================================================
# The speech model for dictation, prepared for Apple's Neural Engine
# ==============================================================================
#     ./build_files/mac-speech-model.sh OUTPUT-FOLDER
#
# Runs on GitHub's ARM computer BEFORE the Mac image is built, never inside it.
# See .github/workflows/build-mac.yml, which keeps the result, so this only runs
# again when this file changes or GitHub has thrown the old result away.
#
# The Neural Engine cannot open an ordinary speech model. Aurora's compiler,
# vane, has to translate it first. Nobody publishes a translated one, so we make
# it: build the compiler, fetch the model, translate it. Most of the time goes
# into building the compiler, which proves its own rules correct as it builds.
#
#   compiler  vane, github.com/aurora-silicon/vane, MIT
#   its tool  Lean 4.35.0, the version vane's own flake.lock leads to
#   model     Moonshine Base, English, by Useful Sensors, MIT
#   target    h17, the Neural Engine in the MacBook Neo and the M5 Macs
#
# Every download is compared with the fingerprint written here. To move to
# something newer, change the fingerprints on purpose.
# ==============================================================================
set -euo pipefail

[ "$#" -eq 1 ] || { echo "usage: $0 OUTPUT-FOLDER" >&2; exit 2; }
[ "$(uname -m)" = "aarch64" ] || { echo "This needs an ARM computer." >&2; exit 1; }

LEAN_VERSION="4.35.0"
LEAN_SHA256="c8f0f8a3920e839718b1343e6781fd80a3e9b1024fbcd7078eb30f54e806b028"
VANE_COMMIT="3176eeb1f48345aa85e2194e72446bdb43e39c91"
MODEL="moonshine-ai/moonshine-base"
MODEL_REVISION="7a73d8d55ac0ba2ef3ae761593f6784b51f96dcf"
MODEL_SHA256="e020c79d0a979a7ec099f718ff1cd2f19e92aead230d69654bca5975a8e1b862"
TARGET="h17"

OUT="$(realpath -m "$1")"
WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT
fetch() { curl --fail --location --silent --show-error --retry 3 --output "$2" "$1"; }

echo "== Lean ${LEAN_VERSION}"
fetch "https://github.com/leanprover/lean4/releases/download/v${LEAN_VERSION}/lean-${LEAN_VERSION}-linux_aarch64.tar.zst" "${WORK}/lean.tar.zst"
echo "${LEAN_SHA256}  ${WORK}/lean.tar.zst" | sha256sum -c -
mkdir "${WORK}/lean"
tar --zstd -xf "${WORK}/lean.tar.zst" -C "${WORK}/lean" --strip-components=1
rm "${WORK}/lean.tar.zst"
export PATH="${WORK}/lean/bin:${PATH}"
lean --version

echo "== The model, ${MODEL}"
mkdir "${WORK}/model"
address="https://huggingface.co/${MODEL}/resolve/${MODEL_REVISION}"
fetch "${address}/model.safetensors" "${WORK}/model/model.safetensors"
echo "${MODEL_SHA256}  ${WORK}/model/model.safetensors" | sha256sum -c -
# The small files are named by git's own fingerprint for them.
while read -r fingerprint file; do
    fetch "${address}/${file}" "${WORK}/model/${file}"
    got="$(git hash-object --no-filters "${WORK}/model/${file}")"
    [ "${got}" = "${fingerprint}" ] || { echo "::error::${file} is not the file we chose (${got})" >&2; exit 1; }
    echo "${file}: OK"
done << 'FILES'
0c2b3be463991651dcaca38e54af9027b16d3844 config.json
89bced1395c3079ad607372a09dd2e854b7165b8 generation_config.json
62eefa35d34fc93b41abdd355b6ed96823fed265 tokenizer.json
FILES

echo "== The compiler, vane ${VANE_COMMIT}"
git init --quiet "${WORK}/vane"
git -C "${WORK}/vane" fetch --quiet --depth 1 https://github.com/aurora-silicon/vane.git "${VANE_COMMIT}"
git -C "${WORK}/vane" checkout --quiet --detach FETCH_HEAD
[ "$(git -C "${WORK}/vane" rev-parse HEAD)" = "${VANE_COMMIT}" ]
started="${SECONDS}"
(cd "${WORK}/vane" && lake build vane)
echo "The compiler took $(((SECONDS - started) / 60)) minutes to build."

echo "== Translating the model for ${TARGET}"
# The exporter refuses to finish unless the compiler vouches for every piece,
# and it checks each finished piece a second time.
rm -rf "${OUT}"
mkdir -p "${OUT}"
python3 "${WORK}/vane/scripts/export_moonshine.py" --model "${WORK}/model" \
    --target "${TARGET}" --vane "${WORK}/vane/.lake/build/bin/vane" --out "${OUT}"

# The exporter writes down the folder it read from. Say where that came from.
python3 - "${OUT}/manifest.json" "${MODEL}@${MODEL_REVISION}" << 'PY'
import json, pathlib, sys
path = pathlib.Path(sys.argv[1])
manifest = json.loads(path.read_text())
manifest["model_name"] = sys.argv[2]
path.write_text(json.dumps(manifest, indent=2) + "\n")
PY
cat > "${OUT}/WHERE-FROM.txt" << TEXT
Moonshine Base (English), by Useful Sensors, Inc. MIT licence.
From https://huggingface.co/${MODEL}, revision ${MODEL_REVISION}
Translated for Apple's Neural Engine (${TARGET}) with
https://github.com/aurora-silicon/vane, commit ${VANE_COMMIT}
by build_files/mac-speech-model.sh in github.com/stoneharborent/aquarius-os
TEXT
(cd "${OUT}" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
du -sh "${OUT}"
