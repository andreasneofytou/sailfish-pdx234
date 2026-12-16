#!/usr/bin/env bash
# Applies this port's changes to the synced Android tree in $ANDROID_ROOT (default ~/hadk).
# Safe to run repeatedly, e.g. after every repo sync.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="${ANDROID_ROOT:-$HOME/hadk}"

# Sailfish kernel config fragment, appended after the LineageOS fragments.
cp "$HERE/kernel/sailfish.config" "$ROOT/kernel/sony/sm8550/arch/arm64/configs/vendor/sony/sailfish.config"
BC="$ROOT/device/sony/pdx234/BoardConfig.mk"
grep -q 'vendor/sony/sailfish.config' "$BC" || \
    sed -i 's#^TARGET_KERNEL_CONFIG += vendor/sony/pdx234.config$#&\nTARGET_KERNEL_CONFIG += vendor/sony/sailfish.config#' "$BC"
grep -n 'TARGET_KERNEL_CONFIG' "$BC"
