#!/bin/bash
# Collect everything install.sh needs in one folder.
#
# Usage: make-installer.sh ROOTFS.tar.bz2 [OUTPUT_FOLDER]
#
# The images are the ones proven on the phone. installer/tested-images.sha256 lists them; a
# rebuilt image is accepted with a warning. Sony's proprietary files are inside vendor.img and
# odm.img, so look at the licences before passing the folder on.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")/.."

[ $# -ge 1 ] || { sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 1; }
ROOTFS=$(realpath "$1")
OUT=$(realpath -m "${2:-$HOME/hadk-installer/sailfishos-pdx234-$(date +%Y%m%d)}")
HAL=$HOME/hadk/out/target/product/pdx234
SYS=$HOME/hadk-syspart/out/target/product/pdx234
FLASH=$HOME/hadk-syspart/flash

[ ! -e "$OUT" ] || { echo "$OUT already exists" >&2; exit 1; }
mkdir -p "$OUT"
put() { cp --reflink=auto "$1" "$OUT/$2.img"; }
for p in system system_ext product vendor odm; do put "$SYS/$p.img" $p; done
# The kernel modules must come from the hybris kernel, not from the system tree's own build:
# vendor_dlkm is $HAL/vendor_dlkm.img, system_dlkm is an ext4 image made from $HAL/system_dlkm.
put "$FLASH/vendor_dlkm_hybris.raw" vendor_dlkm
put "$FLASH/system_dlkm_hybris.raw" system_dlkm
put "$HAL/hybris-boot.img" boot
put "$HAL/hybris-init_boot.img" init_boot
put "$FLASH/vendor_boot-lsm.img" vendor_boot
put "$HAL/dtbo.img" dtbo
grep -aq 'lsm=landlock' "$OUT/vendor_boot.img" || {
    echo "vendor_boot does not switch SELinux off, Android's services would not start" >&2; exit 1; }

(cd "$OUT" && sha256sum --quiet -c "$OLDPWD/installer/tested-images.sha256") ||
    echo "WARNING: these images differ from the ones tested on the phone"
scripts/make-userdata-image.py "$ROOTFS" "$OUT/userdata.img"
cp installer/install.sh "$OUT/"
(cd "$OUT" && sha256sum -- *.img > SHA256SUMS)
"$OUT/install.sh" --dry-run
du -sh "$OUT"
