#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT/build/module-cache"
swiftc -module-cache-path "$ROOT/build/module-cache" \
    "$ROOT/HapticMaster/PushTest.swift" "$ROOT/Tests/PushTests.swift" \
    -framework UserNotifications -o "$ROOT/build/push-tests"
"$ROOT/build/push-tests"
