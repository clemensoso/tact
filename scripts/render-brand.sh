#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/prepare-cache.sh"
swiftc -module-cache-path "$TACT_MODULE_CACHE" "$ROOT/Sources/TactMarkGeometry.swift" \
    "$ROOT/scripts/render-brand.swift" -o "$ROOT/build/render-brand"
"$ROOT/build/render-brand" "$ROOT/Brand/icon.png"
