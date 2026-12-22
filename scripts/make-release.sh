#!/bin/bash
# Turn an installer folder (from make-installer.sh) into files for a public download.
#
# Usage: make-release.sh INSTALLER_FOLDER [OUTPUT_FOLDER]
#
# What it changes compared with the installer folder:
#   - userdata.img gets /init_disable_telnet in the Sailfish root, so the phone no longer opens
#     hybris-boot's password-less root shell (telnet, port 2323) over USB at every start.
#     Porters who want it back delete that file on the phone.
#   - every image is compressed with zstd. install.sh unpacks them before flashing.
#   - SHA256SUMS lists the unpacked images, SHA256SUMS.download the files as downloaded.
# Every file must stay under 2 GiB, the limit for one file in a GitHub release.
set -euo pipefail
[ $# -ge 1 ] || { sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 1; }
IN=$(realpath "$1")
OUT=$(realpath -m "${2:-$HOME/hadk-release/$(basename "$IN")}")
REPO=$(dirname "$(realpath "$0")")/..
ROOT=/.stowaways/sailfishos
LIMIT=$((2 * 1024 * 1024 * 1024 - 1))
# Half the processors: compressing should not make the computer unusable.
THREADS=$(( $(nproc) / 2 )); [ "$THREADS" -ge 1 ] || THREADS=1

die() { echo "ERROR: $*" >&2; exit 1; }
command -v zstd >/dev/null || die "zstd is not installed"
command -v debugfs >/dev/null || die "debugfs (e2fsprogs) is not installed"
[ -f "$IN/userdata.img" ] && [ -f "$IN/SHA256SUMS" ] || die "$IN is not an installer folder"
[ ! -e "$OUT" ] || die "$OUT already exists"

echo "Checking the installer folder"
(cd "$IN" && sha256sum --quiet -c SHA256SUMS) || die "the installer folder is damaged"

mkdir -p "$OUT"
trap 'rm -f "$OUT"/*.img "$OUT"/.empty' EXIT

echo "Switching off the USB debug shell in userdata.img"
cp --reflink=auto "$IN/userdata.img" "$OUT/userdata.img"
debugfs -R "stat $ROOT/init-debug" "$OUT/userdata.img" 2>/dev/null | grep -q Inode: ||
    die "$ROOT/init-debug is not in userdata.img, is this a Sailfish image?"
: > "$OUT/.empty"
debugfs -w -R "write $OUT/.empty $ROOT/init_disable_telnet" "$OUT/userdata.img" >/dev/null 2>&1
debugfs -R "stat $ROOT/init_disable_telnet" "$OUT/userdata.img" 2>/dev/null | grep -q Inode: ||
    die "could not add init_disable_telnet"
e2fsck -fn "$OUT/userdata.img" >/dev/null 2>&1 || die "userdata.img does not pass e2fsck after the change"

(cd "$IN" && ls -- *.img) | while read -r img; do
    [ -f "$OUT/$img" ] || cp --reflink=auto "$IN/$img" "$OUT/$img"
done
(cd "$OUT" && sha256sum -- *.img > SHA256SUMS)

for img in "$OUT"/*.img; do
    echo "Compressing $(basename "$img")"
    zstd -q -19 --long=27 -T"$THREADS" --rm "$img" -o "$img.zst"
done

cp "$REPO/installer/install.sh" "$OUT/"
cp "$REPO/LICENSE" "$OUT/LICENSE-scripts"
(cd "$OUT" && sha256sum -- *.zst install.sh SHA256SUMS > SHA256SUMS.download)

for f in "$OUT"/*; do
    [ "$(stat -c %s "$f")" -le $LIMIT ] || die "$(basename "$f") is bigger than 2 GiB"
done
"$OUT/install.sh" --dry-run >/dev/null || die "install.sh --dry-run fails on the release"
rm -f "$OUT"/*.img
ls -l "$OUT"
du -sh "$OUT"
