#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
out=${1:?Indica un directorio de salida}
mkdir -p "$out/local"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
bash engine/fetch.sh "$tmp/core"
(cd "$tmp/core" && sha256sum -c -) < engine/models.sha256
git -C "$tmp/core" apply "$PWD/engine/silencio.patch"
mkdir "$tmp/core/examples"
cp engine/*.rs "$tmp/core/examples/"
cargo build --manifest-path "$tmp/core/Cargo.toml" --offline --release --examples
cp "$tmp/core/target/release/examples/"{dictado,transcribe} "$out/local/"
for model in en-es-it-pt.tzf silero_vad.onnx tinypar.tpar; do
  gzip -dc "$tmp/core/models/$model.gz" > "$out/local/$model"
done
cp app/* "$out/"
if pkg-config --exists Fcitx5Core; then
  g++ -std=c++20 -O2 -Wall -shared -fPIC fcitx/bridge.cpp -o "$out/libtinyasr.so" $(pkg-config --cflags --libs Fcitx5Core)
fi
