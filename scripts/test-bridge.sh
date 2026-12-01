#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT/build/module-cache"
swiftc -module-cache-path "$ROOT/build/module-cache" \
    "$ROOT/HapticMaster/HIDPPProtocol.swift" "$ROOT/HapticMaster/BridgeRequest.swift" \
    "$ROOT/HapticMaster/WebServer.swift" "$ROOT/Tests/BridgeLive/main.swift" \
    -o "$ROOT/build/bridge-tests"
"$ROOT/build/bridge-tests"
