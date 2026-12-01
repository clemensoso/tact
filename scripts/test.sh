#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT/build/module-cache"
swiftc -module-cache-path "$ROOT/build/module-cache" \
    "$ROOT/HapticMaster/HIDPPProtocol.swift" "$ROOT/HapticMaster/BridgeRequest.swift" \
    "$ROOT/Tests/main.swift" -o "$ROOT/build/protocol-tests"
"$ROOT/build/protocol-tests"
for folder in extension extension_firefox HapticMaster_FirefoxExtension; do
    for file in "$ROOT/$folder/"*.js; do node --check "$file"; done
done
