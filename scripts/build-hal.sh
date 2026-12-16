#!/usr/bin/env bash
# Builds the Android side (hybris-hal and droidmedia) on the host.
# Loads ~/.hadk.env first: droidmedia picks 32 or 64 bit from PORT_ARCH, and
# without it builds nothing on this 64-bit-only phone.
# Usage: scripts/build-hal.sh [make targets...]   (default: hybris-hal droidmedia)
set -euo pipefail
source "$HOME/.hadk.env"
cd "$ANDROID_ROOT"
mkdir -p "$HOME/hadk-logs"
targets="${*:-hybris-hal droidmedia}"
log="$HOME/hadk-logs/$(echo "$targets" | tr ' ' '+').log"
echo "Building $targets, log: $log"
bash -c "source build/envsetup.sh >/dev/null && breakfast $DEVICE >/dev/null && make -j$(nproc) $targets" > "$log" 2>&1
