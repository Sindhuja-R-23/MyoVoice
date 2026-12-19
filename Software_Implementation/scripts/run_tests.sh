#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cmake -S "$ROOT" -B "$ROOT/build"
cmake --build "$ROOT/build" -j2
ctest --test-dir "$ROOT/build" --output-on-failure
python3 -m unittest discover -s "$ROOT/tests/python" -v
