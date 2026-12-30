#!/usr/bin/env bash
set -euo pipefail
out=${1:?Indica un directorio temporal}
rev=c2e03f26442ab2e4b9e14c3919a85eede2f86d84
git init -q "$out"
git -C "$out" remote add origin https://github.com/dkaraush/tinyasr.git
git -C "$out" sparse-checkout set --no-cone /Cargo.toml /src/ /LICENSE /models/en-es-it-pt.tzf.gz /models/silero_vad.onnx.gz /models/tinypar.tpar.gz
git -C "$out" fetch -q --depth=1 --filter=blob:none origin "$rev"
git -C "$out" checkout -q --detach "$rev"
