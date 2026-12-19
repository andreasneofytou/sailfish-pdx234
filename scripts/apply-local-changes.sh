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

# SELinux off in the kernel: Sailfish loads no policy, and a kernel with SELinux initialised but no
# policy makes every Android service manager access check fail. Leaving it out of the LSM list
# turns it off entirely (the kernel has no SECURITY_SELINUX_BOOTPARAM for selinux=0). The patched
# service managers (patches/syspart-*-no-selinux.patch) then allow everything.
BCC="$ROOT/device/sony/sm8550-common/BoardConfigCommon.mk"
grep -q '^BOARD_KERNEL_CMDLINE += lsm=' "$BCC" || \
    sed -i 's#^BOARD_KERNEL_CMDLINE += nosoftlockup$#&\nBOARD_KERNEL_CMDLINE += lsm=landlock,lockdown,yama,loadpin,safesetid,integrity,bpf#' "$BCC"
grep -n 'BOARD_KERNEL_CMDLINE' "$BCC"

# Patches to synced repos, kept as git commits so they survive until the next repo sync.
for dir in "$HERE"/patches/*/; do
    name="$(basename "$dir")"
    case "$name" in
        hybris-boot) repo_path="$ROOT/hybris/hybris-boot" ;;
        droidmedia) repo_path="$ROOT/external/droidmedia" ;;
        dhd) repo_path="$ROOT/rpm/dhd" ;;
        system-core) repo_path="$ROOT/system/core" ;;
        frameworks-av) repo_path="$ROOT/frameworks/av" ;;
        # Applied by sdk-build.sh, these are built in the Sailfish SDK
        bluebinder|audiosystem-passthrough|usb-moded|libncicore|nfcd-binder-plugin) continue ;;
        system-apex) repo_path="$ROOT/system/apex" ;;
        *) echo "Unknown patch folder $name" >&2; exit 1 ;;
    esac
    for p in "$dir"*.patch; do
        subject="$(git mailinfo -b /dev/null /dev/null < "$p" | sed -n 's/^Subject: //p')"
        # No grep -q: it stops reading early, git log then dies of SIGPIPE and pipefail makes the
        # check fail although the patch is there.
        if git -C "$repo_path" log --format=%s | grep -xF "$subject" >/dev/null; then
            echo "already applied: $subject"
        else
            git -C "$repo_path" am --keep-non-patch "$p"
        fi
    done
done
