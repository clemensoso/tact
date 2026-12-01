# Sourced after ROOT is set. Swift module caches contain absolute paths.
TACT_MODULE_CACHE="$ROOT/build/module-cache"
if [[ -d "$TACT_MODULE_CACHE" ]] && [[ "$(cat "$ROOT/build/cache-root" 2>/dev/null || true)" != "$ROOT" ]]; then
    rm -rf "$TACT_MODULE_CACHE"
fi
mkdir -p "$TACT_MODULE_CACHE"
printf '%s' "$ROOT" > "$ROOT/build/cache-root"
