#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/prepare-cache.sh"
swiftc -module-cache-path "$ROOT/build/module-cache" \
    "$ROOT/Sources/HIDPPProtocol.swift" "$ROOT/Sources/HapticPattern.swift" "$ROOT/Sources/BridgeRequest.swift" \
    "$ROOT/Sources/WebServer.swift" "$ROOT/Tests/BridgeLive/main.swift" \
    -o "$ROOT/build/bridge-tests"
"$ROOT/build/bridge-tests"
