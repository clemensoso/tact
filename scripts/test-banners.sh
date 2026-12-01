#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/prepare-cache.sh"
swiftc -module-cache-path "$TACT_MODULE_CACHE" "$ROOT/Sources/BannerPresence.swift" \
    "$ROOT/Tests/BannerTests.swift" -o "$ROOT/build/banner-tests"
"$ROOT/build/banner-tests"
