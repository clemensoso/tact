#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/prepare-cache.sh"
swiftc -module-cache-path "$TACT_MODULE_CACHE" "$ROOT/Sources/MouseConnection.swift" \
    "$ROOT/Tests/MouseTests.swift" -o "$ROOT/build/mouse-tests"
"$ROOT/build/mouse-tests"
