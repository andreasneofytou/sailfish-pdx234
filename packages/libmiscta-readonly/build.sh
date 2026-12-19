#!/usr/bin/env bash
# Builds libmiscta.so with the clang of the Android tree and puts it into droid-config.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="${ANDROID_ROOT:-$HOME/hadk}"
CLANG="$(ls -d "$ROOT"/prebuilts/clang/host/linux-x86/clang-r*/bin | sort | tail -1)"
OUT="$HERE/../../droid-config/sparse/usr/libexec/droid-hybris/system/lib64/libmiscta.so"
mkdir -p "$(dirname "$OUT")"
"$CLANG/clang" --target=aarch64-linux-android35 -O2 -Wall -Wextra -Werror -std=c11 -fPIC -shared \
    -nostdlib -ffreestanding -fno-stack-protector -fvisibility=hidden -fuse-ld=lld \
    -Wl,-soname,libmiscta.so -Wl,--no-undefined -Wl,-z,max-page-size=16384 -Wl,--build-id=none \
    -Wl,-s -o "$OUT" "$HERE/miscta.c"
ls -l "$OUT"
