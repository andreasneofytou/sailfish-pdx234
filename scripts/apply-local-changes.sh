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

# Patches to synced repos, kept as git commits so they survive until the next repo sync.
for dir in "$HERE"/patches/*/; do
    name="$(basename "$dir")"
    case "$name" in
        hybris-boot) repo_path="$ROOT/hybris/hybris-boot" ;;
        droidmedia) repo_path="$ROOT/external/droidmedia" ;;
        dhd) repo_path="$ROOT/rpm/dhd" ;;
        *) echo "Unknown patch folder $name" >&2; exit 1 ;;
    esac
    for p in "$dir"*.patch; do
        subject="$(sed -n 's/^Subject: \[PATCH\] //p' "$p")"
        if git -C "$repo_path" log --format=%s | grep -qxF "$subject"; then
            echo "already applied: $subject"
        else
            git -C "$repo_path" am "$p"
        fi
    done
done
