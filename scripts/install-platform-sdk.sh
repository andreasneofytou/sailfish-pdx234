#!/usr/bin/env bash
# Installs the Sailfish OS Platform SDK chroot and the Ubuntu HABUILD chroot.
# Needs sudo, so run it yourself: ! bash ~/Projects/sailfish-pdx234/scripts/install-platform-sdk.sh
# Follows https://docs.sailfishos.org/Tools/Platform_SDK/Installation/ and
# https://hadk.sailfishos.org/setupsdk/
set -euo pipefail

PLATFORM_SDK_ROOT=/srv/sailfishos
DL="$HOME/hadk-downloads"
SDK_TARBALL=Jolla-latest-SailfishOS_Platform_SDK_Chroot-i486.tar.bz2
UBU_TARBALL=ubuntu-focal-20210531-android-rootfs.tar.bz2

mkdir -p "$DL"
cd "$DL"

# Two concurrent downloads appending to the same .part file corrupt it.
exec 9>"$DL/.lock"
flock -n 9 || { echo "Another download into $DL is running; wait for it to finish." >&2; exit 1; }

# Downloads go to a .part file that resumes after a dropped connection; only a
# complete, intact archive is renamed into place.
fetch() {
    local url="$1" file="$2"
    [ -f "$file" ] && return 0
    curl -fL --retry 10 --retry-all-errors --retry-delay 5 -C - -o "$file.part" "$url"
    bzip2 -t "$file.part"
    mv "$file.part" "$file"
}
fetch "https://releases.sailfishos.org/sdk/installers/latest/$SDK_TARBALL" "$SDK_TARBALL"
fetch "https://releases.sailfishos.org/ubu/$UBU_TARBALL" "$UBU_TARBALL"

if [ ! -x "$PLATFORM_SDK_ROOT/sdks/sfossdk/sdk-chroot" ]; then
    sudo mkdir -p "$PLATFORM_SDK_ROOT/sdks/sfossdk"
    sudo tar --numeric-owner -p -xjf "$SDK_TARBALL" -C "$PLATFORM_SDK_ROOT/sdks/sfossdk"
fi

if [ ! -d "$PLATFORM_SDK_ROOT/sdks/ubuntu/usr" ]; then
    sudo mkdir -p "$PLATFORM_SDK_ROOT/sdks/ubuntu"
    sudo tar --numeric-owner -xjf "$UBU_TARBALL" -C "$PLATFORM_SDK_ROOT/sdks/ubuntu"
fi

# Shell setup (the SDK chroot runs bash, so this goes into ~/.bashrc).
if ! grep -q 'sfossdk=' "$HOME/.bashrc" 2>/dev/null; then
    cat >> "$HOME/.bashrc" <<'EOF'

# Sailfish OS Platform SDK
export PLATFORM_SDK_ROOT=/srv/sailfishos
alias sfossdk=$PLATFORM_SDK_ROOT/sdks/sfossdk/sdk-chroot
if [[ $SAILFISH_SDK ]]; then
  PS1="PlatformSDK $PS1"
  hadk() { source $HOME/.hadk.env; echo "Env setup for $DEVICE"; }
  hadk
fi
EOF
fi

if ! grep -q 'HABUILD_SDK' "$HOME/.mersdkubu.profile" 2>/dev/null; then
    cat >> "$HOME/.mersdkubu.profile" <<'EOF'
function hadk() { source $HOME/.hadk.env; echo "Env setup for $DEVICE"; }
export PS1="HABUILD_SDK [\${DEVICE}] $PS1"
hadk
EOF
fi

cp -n "$(dirname "$0")/../hadk.env" "$HOME/.hadk.env"

echo
echo "Done. Platform SDK: $PLATFORM_SDK_ROOT/sdks/sfossdk, HABUILD: $PLATFORM_SDK_ROOT/sdks/ubuntu"
echo "Enter the SDK with: bash -ic sfossdk"
