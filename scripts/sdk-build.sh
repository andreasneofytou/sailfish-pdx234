#!/bin/bash
# Runs INSIDE the Sailfish Platform SDK. Start it from a host terminal with:
#   sfossdk bash ~/Projects/sailfish-pdx234/scripts/sdk-build.sh [steps...]
# (sfossdk asks for the host sudo password once; inside the SDK sudo needs none.)
#
# Steps, in order, default all of them:
#   tools     install android-tools-hadk, kmod, createrepo_c
#   targets   create the 5.1.0.11 tooling and the sony-pdx234-aarch64 target
#   droid-hal build_packages.sh --droid-hal
#   configs   build_packages.sh --configs
#   mw        build_packages.sh --mw
#   sensors   hybris-libsensorfw-qt5-binder from sensorfw $SENSORFW_TAG (see below)
#   bluetooth bluebinder $BLUEBINDER_TAG plus patches/bluebinder
#   callaudio audiosystem-passthrough $PASSTHROUGH_TAG plus patches/audiosystem-passthrough
#   usbmoded  usb-moded $USB_MODED_TAG plus patches/usb-moded
#   nfc       libncicore $NCICORE_TAG and nfcd-binder-plugin $NFC_PLUGIN_TAG plus their patches
#   netd      packages/droid-netd-stub, needed for mobile data
#   gg        build_packages.sh --gg
#   gstdroid  droidmedia-devel and gst-droid $GST_DROID_TAG, after gg
#   geckocam  gecko-camera-droid-plugin $GECKO_CAMERA_TAG plus its patch, after gstdroid
#   version   build_packages.sh --version
#   mic       build the rootfs image (build_packages.sh --mic), not part of the default run
#
# Each run logs to ~/hadk-logs/sdk-<step>.log; the run stops at the first failing step.
set -euo pipefail

source ~/.hadk.env
RELEASE=5.1.0.11
TOOLING=SailfishOS-$RELEASE
TARGET=$VENDOR-$DEVICE-$PORT_ARCH
# Sailfish OS 5.1.0.11 ships sensorfw 0.15.1, which only speaks HIDL. Android 16's sensor HAL is
# AIDL only, supported since 0.15.2. The stock sensor daemon stays, only the hybris part is built.
SENSORFW_TAG=0.15.3
# The WCN785x Bluetooth firmware advertises a command it rejects; the patch lets bluebinder hide it.
BLUEBINDER_TAG=1.0.22
# The radio offers its call audio interface as AIDL only; the patch adds support for that.
PASSTHROUGH_TAG=1.3.1
# The version in Sailfish OS 5.1.0.11. The patch makes USB networking work after a controller reset.
USB_MODED_TAG=mer/0.86.0+mer69
# The NFC chip (SN220) rejects active polling, and its HIDL HAL needs calls that the stock plugin
# does not make. libncicore stays at the version in Sailfish OS 5.1.0.11.
NCICORE_TAG=1.1.31
NFC_PLUGIN_TAG=1.2.1
# droidmedia changed the layout of its codec structures on 2026-09-02. The gst-droid in Sailfish OS
# 5.1.0.11 is older, so AAC decoders never got their codec data and videos did not play.
GST_DROID_TAG=0.20261102.0
# The browser's camera and video plugin uses the same structures. Only the plugin is rebuilt: its
# interface to the gecko-camera library in Sailfish OS 5.1.0.11 (0.1.10) has not changed.
GECKO_CAMERA_TAG=0.2.0
PATCHES=$(cd "$(dirname "${BASH_SOURCE[0]}")/../patches" && pwd)
PACKAGES=$(cd "$(dirname "${BASH_SOURCE[0]}")/../packages" && pwd)
DL=$HOME/hadk-downloads
LOGS=$HOME/hadk-logs
mkdir -p "$LOGS"

steps=("$@")
[ ${#steps[@]} -eq 0 ] && steps=(tools targets droid-hal configs mw sensors bluetooth callaudio usbmoded nfc netd gg gstdroid geckocam version)

run_step() {
    case "$1" in
    tools)
        # Exit code 106 only means a repository could not be refreshed (adaptation0 stays
        # empty until build_packages.sh fills the local repo); the rpm -q check decides.
        sudo zypper --non-interactive in android-tools-hadk kmod createrepo_c || [ $? -eq 106 ]
        rpm -q android-tools-hadk kmod createrepo_c
        ;;
    targets)
        if sdk-assistant list | grep -q "$TOOLING\$"; then
            echo "tooling $TOOLING already installed"
        else
            sdk-assistant -y create "$TOOLING" "$DL/Sailfish_OS-$RELEASE-Sailfish_SDK_Tooling-i486.tar.7z"
        fi
        if sdk-assistant list | grep -q "$TARGET\$"; then
            echo "target $TARGET already installed"
        else
            sdk-assistant -y create "$TARGET" "$DL/Sailfish_OS-$RELEASE-Sailfish_SDK_Target-aarch64.tar.7z"
        fi
        sdk-assistant list
        # Cross-compile check from the HADK guide
        tmp=$(mktemp -d)
        printf '#include <stdio.h>\nint main(void){puts("Hello, world!");return 0;}\n' > "$tmp/main.c"
        (cd "$tmp" && mb2 -t "$TARGET" build-shell gcc main.c -o test && file test)
        rm -rf "$tmp"
        ;;
    mic)
        # A new folder every time: mic asks before it overwrites one, and nobody is there to answer.
        # build_packages.sh also ends without an error when mic fails, so look for the archive.
        extra=${EXTRA_NAME:--$(date +%Y%m%d-%H%M)}
        cd "$ANDROID_ROOT"
        RELEASE=$RELEASE EXTRA_NAME=$extra rpm/dhd/helpers/build_packages.sh --mic < /dev/null
        ls -la "$ANDROID_ROOT"/SailfishOS*"$DEVICE$extra"/sfe-*.tar.bz2
        ;;
    sensors)
        src=$ANDROID_ROOT/hybris/mw/sensorfw
        [ -d "$src" ] || git clone https://github.com/sailfishos/sensorfw.git "$src"
        git -C "$src" checkout -q "$SENSORFW_TAG"
        cd "$ANDROID_ROOT"
        if ! rpm/dhd/helpers/build_packages.sh --build=hybris/mw/sensorfw \
            --spec=rpm/sensorfw-qt5-binder.spec < /dev/null; then
            tail -40 "$ANDROID_ROOT/hybris/mw/sensorfw.log"
            return 1
        fi
        ls "$ANDROID_ROOT/droid-local-repo/$DEVICE"/hybris-libsensorfw-qt5-binder-*.rpm
        ;;
    bluetooth)
        src=$ANDROID_ROOT/hybris/mw/bluebinder
        [ -d "$src" ] || git clone https://github.com/mer-hybris/bluebinder.git "$src"
        git -C "$src" checkout -q -B pdx234 "$BLUEBINDER_TAG"
        git -C "$src" -c user.name=builder -c user.email=builder@localhost \
            am "$PATCHES"/bluebinder/*.patch
        cd "$ANDROID_ROOT"
        if ! rpm/dhd/helpers/build_packages.sh --build=hybris/mw/bluebinder \
            --spec=rpm/bluebinder.spec < /dev/null; then
            tail -40 "$ANDROID_ROOT/hybris/mw/bluebinder.log"
            return 1
        fi
        ls "$ANDROID_ROOT/droid-local-repo/$DEVICE"/bluebinder-*.rpm
        ;;
    callaudio)
        src=$ANDROID_ROOT/hybris/mw/audiosystem-passthrough
        [ -d "$src" ] || git clone https://github.com/mer-hybris/audiosystem-passthrough.git "$src"
        git -C "$src" checkout -q -B pdx234 "$PASSTHROUGH_TAG"
        git -C "$src" -c user.name=builder -c user.email=builder@localhost \
            am "$PATCHES"/audiosystem-passthrough/*.patch
        cd "$ANDROID_ROOT"
        if ! rpm/dhd/helpers/build_packages.sh --build=hybris/mw/audiosystem-passthrough \
            --spec=rpm/audiosystem-passthrough.spec < /dev/null; then
            tail -40 "$ANDROID_ROOT/hybris/mw/audiosystem-passthrough.log"
            return 1
        fi
        ls "$ANDROID_ROOT/droid-local-repo/$DEVICE"/audiosystem-passthrough-*.rpm
        ;;
    usbmoded)
        src=$ANDROID_ROOT/hybris/mw/usb-moded
        [ -d "$src" ] || git clone --recurse-submodules https://github.com/sailfishos/usb-moded.git "$src"
        git -C "$src" checkout -q -B pdx234 "$USB_MODED_TAG"
        git -C "$src" submodule update --init
        git -C "$src" -c user.name=builder -c user.email=builder@localhost \
            am "$PATCHES"/usb-moded/*.patch
        cd "$ANDROID_ROOT"
        if ! rpm/dhd/helpers/build_packages.sh --build=hybris/mw/usb-moded \
            --spec=rpm/usb-moded.spec < /dev/null; then
            tail -40 "$ANDROID_ROOT/hybris/mw/usb-moded.log"
            return 1
        fi
        ls "$ANDROID_ROOT/droid-local-repo/$DEVICE"/usb-moded-*.rpm
        ;;
    geckocam)
        src=$ANDROID_ROOT/hybris/mw/gecko-camera
        [ -d "$src" ] || git clone https://github.com/sailfishos/gecko-camera.git "$src"
        git -C "$src" checkout -q -B pdx234 "$GECKO_CAMERA_TAG"
        git -C "$src" -c user.name=builder -c user.email=builder@localhost \
            am "$PATCHES"/gecko-camera/*.patch
        cd "$ANDROID_ROOT"
        if ! rpm/dhd/helpers/build_packages.sh --build=hybris/mw/gecko-camera \
            --spec=rpm/gecko-camera-droid-plugin.spec < /dev/null; then
            tail -40 "$ANDROID_ROOT/hybris/mw/gecko-camera.log"
            return 1
        fi
        ls "$ANDROID_ROOT/droid-local-repo/$DEVICE"/gecko-camera-droid-plugin-*.rpm
        ;;
    nfc)
        for spec in "libncicore $NCICORE_TAG" "nfcd-binder-plugin $NFC_PLUGIN_TAG"; do
            read -r name tag <<< "$spec"
            src=$ANDROID_ROOT/hybris/mw/$name
            [ -d "$src" ] || git clone "https://github.com/mer-hybris/$name.git" "$src"
            git -C "$src" checkout -q -B pdx234 "$tag"
            git -C "$src" -c user.name=builder -c user.email=builder@localhost \
                am "$PATCHES/$name"/*.patch
            cd "$ANDROID_ROOT"
            if ! rpm/dhd/helpers/build_packages.sh --build="hybris/mw/$name" \
                --spec="rpm/$name.spec" < /dev/null; then
                tail -40 "$ANDROID_ROOT/hybris/mw/$name.log"
                return 1
            fi
            ls "$ANDROID_ROOT/droid-local-repo/$DEVICE/$name"-*.rpm
        done
        ;;
    gstdroid)
        # The headers must match the droidmedia in external/, so build them from the same commit
        # (--no-local: repo keeps .git/objects as a symlink, which local clones refuse)
        src=$ANDROID_ROOT/hybris/mw/droidmedia-devel
        [ -d "$src" ] || git clone --no-local "$ANDROID_ROOT/external/droidmedia" "$src"
        git -C "$src" fetch -q --tags origin
        git -C "$src" checkout -q --detach "$(git -C "$ANDROID_ROOT/external/droidmedia" rev-parse HEAD)"
        src=$ANDROID_ROOT/hybris/mw/gst-droid
        [ -d "$src" ] || git clone https://github.com/sailfishos/gst-droid.git "$src"
        git -C "$src" checkout -q "$GST_DROID_TAG"
        cd "$ANDROID_ROOT"
        for spec in "droidmedia-devel droidmedia-devel" "gst-droid gst-droid"; do
            read -r name file <<< "$spec"
            if ! rpm/dhd/helpers/build_packages.sh --build="hybris/mw/$name" \
                --spec="rpm/$file.spec" < /dev/null; then
                tail -40 "$ANDROID_ROOT/hybris/mw/$name.log"
                return 1
            fi
        done
        ls "$ANDROID_ROOT/droid-local-repo/$DEVICE"/{droidmedia-devel,gstreamer1.0-droid}-*.rpm
        ;;
    netd)
        # build_packages.sh takes the version from git, so the copy gets a repository of its own
        src=$ANDROID_ROOT/hybris/mw/droid-netd-stub
        mkdir -p "$src"
        cp -r "$PACKAGES"/droid-netd-stub/. "$src"/
        [ -d "$src/.git" ] || git -C "$src" init -q -b main
        git -C "$src" add -A
        git -C "$src" -c user.name=builder -c user.email=builder@localhost \
            commit -q --allow-empty -m "droid-netd-stub"
        git -C "$src" tag -f 1.0
        cd "$ANDROID_ROOT"
        if ! rpm/dhd/helpers/build_packages.sh --build=hybris/mw/droid-netd-stub \
            --spec=rpm/droid-netd-stub.spec < /dev/null; then
            tail -40 "$ANDROID_ROOT/hybris/mw/droid-netd-stub.log"
            return 1
        fi
        ls "$ANDROID_ROOT/droid-local-repo/$DEVICE"/droid-netd-stub-*.rpm
        ;;
    droid-hal|configs|mw|gg|version)
        cd "$ANDROID_ROOT"
        # --mw asks "Build <pkg>? [Y/n/all]" per package; its output goes to the log, so the
        # question would never be seen. Build them all without asking.
        BUILDMW_QUIET=1 rpm/dhd/helpers/build_packages.sh --"$1" < /dev/null
        ;;
    *)
        echo "unknown step: $1" >&2
        exit 2
        ;;
    esac
}

for s in "${steps[@]}"; do
    echo "=== $(date +%T) step $s, log $LOGS/sdk-$s.log"
    if ! (run_step "$s") > "$LOGS/sdk-$s.log" 2>&1; then
        echo "=== step $s FAILED, last lines of $LOGS/sdk-$s.log:"
        tail -25 "$LOGS/sdk-$s.log"
        exit 1
    fi
    echo "=== $(date +%T) step $s done"
done
echo "=== all steps done"
