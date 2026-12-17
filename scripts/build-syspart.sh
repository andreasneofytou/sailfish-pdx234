#!/usr/bin/env bash
# Syncs the clean LineageOS 23.2 tree (no hybris patches) in ~/hadk-syspart and builds the
# Android partition images Sailfish runs on top of: system, vendor, system_ext, product.
# Usage: scripts/build-syspart.sh [nosync]
set -uo pipefail
TREE="$HOME/hadk-syspart"
LOGS="$HOME/hadk-logs"
mkdir -p "$LOGS"
cd "$TREE" || exit 1
if [ "${1:-}" != nosync ]; then
    ok=0
    for i in 1 2 3 4 5 6; do
        if repo sync -c -j3 --no-tags --no-clone-bundle > "$LOGS/syspart-sync.log" 2>&1; then ok=1; echo "sync ok (try $i)"; break; fi
        echo "sync try $i failed: $(grep -m1 -i 'error\|failed' "$LOGS/syspart-sync.log")"
        sleep 600
    done
    [ $ok = 1 ] || { echo "SYNC FAILED"; exit 1; }
fi
echo "build start $(date +%T)"
bash -c "source build/envsetup.sh >/dev/null && breakfast pdx234 >/dev/null && make -j${JOBS:-$(nproc)} systemimage vendorimage systemextimage productimage" > "$LOGS/syspart-build.log" 2>&1
rc=$?
echo "build exit $rc at $(date +%T)"
ls -la out/target/product/pdx234/*.img 2>/dev/null
exit $rc
