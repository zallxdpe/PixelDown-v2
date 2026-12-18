#!/usr/bin/env bash
# Jalankan semua test: logika WebUI (Node) + parser config native (C++ host)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
echo "==> test logika WebUI (node)"
node "$ROOT/test/test-core.js"
echo "==> test parser config native"
CXX="${CXX:-g++}"
"$CXX" -std=c++14 -I "$ROOT/jni" "$ROOT/test/test_parse.cpp" -o "$ROOT/build/test_parse"
"$ROOT/build/test_parse"
echo "==> semua test selesai"
