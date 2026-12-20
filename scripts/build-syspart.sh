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
# Local changes to the syspart tree, as patch file and the project it applies to. repo sync
# resets the projects, so apply each one again unless it is already in place.
PATCHES="$(cd "$(dirname "$0")/../patches" && pwd)"
while read -r patch project; do
    if git -C "$project" apply --check --reverse "$PATCHES/$patch" 2>/dev/null; then
        echo "already applied: $patch"
    elif git -C "$project" apply "$PATCHES/$patch"; then
        echo "applied: $patch"
    else
        echo "PATCH FAILED: $patch"; exit 1
    fi
done <<'LIST'
syspart-build-make-no-webview.patch build/make
syspart-frameworks-native-servicemanager-no-selinux.patch frameworks/native
syspart-hwservicemanager-no-selinux.patch system/hwservicemanager
syspart-connectivity-netbpfload-allow-existing-programs.patch packages/modules/Connectivity
syspart-interfaces-fingerprint-2.1-static.patch hardware/interfaces
LIST

echo "build start $(date +%T)"
bash -c "source build/envsetup.sh >/dev/null && breakfast pdx234 >/dev/null && make -j${JOBS:-$(nproc)} systemimage vendorimage systemextimage productimage android.hardware.biometrics.fingerprint@2.1-service" > "$LOGS/syspart-build.log" 2>&1
rc=$?
echo "build exit $rc at $(date +%T)"
ls -la out/target/product/pdx234/*.img 2>/dev/null
exit $rc
