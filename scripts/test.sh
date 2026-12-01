#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/prepare-cache.sh"
swiftc -module-cache-path "$ROOT/build/module-cache" \
    "$ROOT/Sources/HIDPPProtocol.swift" "$ROOT/Sources/HapticPattern.swift" "$ROOT/Sources/BridgeRequest.swift" \
    "$ROOT/Tests/main.swift" -o "$ROOT/build/protocol-tests"
"$ROOT/build/protocol-tests"
for file in "$ROOT/Browser/Shared/"*.js; do node --check "$file"; done
node "$ROOT/Tests/browser.test.cjs"
python3 "$ROOT/scripts/package-extensions.py"
