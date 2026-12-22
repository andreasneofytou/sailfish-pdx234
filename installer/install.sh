#!/bin/bash
# Install Sailfish OS on a Sony Xperia 1 V (pdx234), slot B. ERASES EVERYTHING ON THE PHONE.
#
# Usage: ./install.sh             check, ask, install
#        ./install.sh --dry-run   check the files and print the commands, without using a phone
#
# Needs: an unlocked bootloader, LineageOS installed (its recovery provides fastbootd and its
# firmware has to be in both slots), `fastboot` from Android's platform-tools, and `zstd` to
# unpack a downloaded release (about 10 GB of free space).
# Connect the phone straight to the computer, not through a hub, and put it in fastboot mode:
# switched off, hold Volume Up while plugging in the cable.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"

DRY=0
case "${1:-}" in
    "") ;;
    --dry-run) DRY=1 ;;
    *) sed -n '2,11s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac

LOGICAL="system system_ext product vendor odm vendor_dlkm system_dlkm"
BOOT="boot init_boot vendor_boot dtbo"

die() { echo "ERROR: $*" >&2; exit 1; }
run() { echo "+ fastboot $*"; [ $DRY = 1 ] || fastboot "$@"; }
# fastboot prints variables on stderr as "name: value".
var() { timeout 10 fastboot getvar "$1" 2>&1 | sed -n "s/^$1: *//p" | tr -d '\r' | head -1; }
wait_for_fastbootd() {
    [ $DRY = 1 ] && return
    for _ in $(seq 1 40); do
        [ "$(var is-userspace || true)" = yes ] && return
        sleep 2
    done
    die "the phone did not come back in fastbootd. Try another USB port, without a hub."
}
interrupted() {
    [ $? = 0 ] && return
    echo >&2
    echo "The installation stopped halfway and the phone is set to start slot A (Android), which can" >&2
    echo "erase the data partition. Put the phone in fastboot mode and run this script again. If" >&2
    echo "nothing was flashed yet, 'fastboot set_active b' goes back to what was in slot B." >&2
}

# A downloaded release has the images compressed (NAME.img.zst). Unpack them first.
if ls -- *.img.zst >/dev/null 2>&1; then
    if [ -f SHA256SUMS.download ]; then
        echo "Checking the downloaded files"
        sha256sum --quiet -c SHA256SUMS.download || die "some downloaded files are damaged, download them again"
    fi
    command -v zstd >/dev/null || die "zstd is not installed (it unpacks the images)"
    free_kb=$(df -Pk . | awk 'NR==2 {print $4}')
    [ "$free_kb" -gt $((10 * 1024 * 1024)) ] || die "unpacking needs about 10 GB of free space in this folder"
    for z in *.img.zst; do
        img=${z%.zst}
        [ -f "$img" ] && continue
        echo "Unpacking $z"
        zstd -q -d --long=27 -o "$img.part" -- "$z"
        mv -- "$img.part" "$img"
    done
fi

echo "Checking the files"
sha256sum --quiet -c SHA256SUMS || die "some files are damaged, copy them again"
for p in $LOGICAL $BOOT userdata; do
    [ -f "$p.img" ] || die "$p.img is missing"
    grep -q " [ *]\?$p.img\$" SHA256SUMS || die "$p.img is not in SHA256SUMS"
done

if [ $DRY = 0 ]; then
    command -v fastboot >/dev/null || die "fastboot is not installed"
    count=$(fastboot devices | grep -c fastboot || true)
    [ "$count" = 1 ] || die "expected one phone in fastboot mode, found $count"
    product=$(var product)
    case "$product" in
        *pdx234*|*PDX234*|*XQ-DQ*) ;;
        *) die "this phone calls itself '$product', not pdx234" ;;
    esac
    [ "$(var unlocked)" = yes ] || die "the bootloader is locked"
    echo
    echo "This replaces Android in slot B and ERASES EVERYTHING on the phone:"
    echo "apps, accounts, photos, messages. It cannot be undone."
    read -r -p "Type ERASE to continue: " answer
    [ "$answer" = ERASE ] || die "stopped, nothing was changed"
fi

# The bootloader refuses init_boot and does not know the partitions inside "super", so this needs
# fastbootd. Slot A's recovery has one; slot B's may not start any more with Sailfish's kernel.
[ $DRY = 1 ] || trap interrupted EXIT
run set_active a
run reboot fastboot
wait_for_fastbootd

if [ $DRY = 0 ]; then
    # fastbootd refuses to write while an Android update is half installed.
    status=$(var snapshot-update-status)
    case "$status" in
        ""|none) ;;
        *) echo "Cancelling the unfinished Android update ($status)"; run snapshot-update cancel ;;
    esac
fi

for p in $LOGICAL; do
    if [ $DRY = 0 ] && [ "$(var "is-logical:${p}_b")" != yes ]; then
        run create-logical-partition "${p}_b" 0
    fi
    run flash "${p}_b" "$p.img"
done
for p in $BOOT; do
    run flash "${p}_b" "$p.img"
done
run flash userdata userdata.img
# Last, so that an interrupted installation does not leave a half-written slot B active.
run set_active b
run reboot

echo
echo "Done. The first start takes a few minutes."
echo "Do not switch back to slot A: LineageOS would erase Sailfish's data."
