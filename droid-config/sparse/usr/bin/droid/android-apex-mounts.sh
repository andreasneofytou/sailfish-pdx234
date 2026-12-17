#!/bin/sh
# Show Android's APEX mounts to Sailfish.
#
# droid-hal-init runs in a mount namespace of its own (PrivateTmp=true), which receives mounts
# from the host but never sends any back. apexd mounts every APEX image under /apex there, so
# the host's /apex stays empty, and libraries that libhybris loads into Sailfish processes
# cannot find what lives in an APEX (gst-droid aborts on libandroidicu.so, leaving the camera
# app on a colour bar test picture). Mount the same images, read-only, on the host's /apex.

wait_s=180
P=
while [ $wait_s -gt 0 ]; do
    P=$(pidof droid-hal-init | tr ' ' '\n' | sort -n | head -1)
    if [ -n "$P" ] && [ "$(chroot /proc/$P/root /system/bin/getprop apexd.status 2>/dev/null)" = "ready" ]; then
        break
    fi
    sleep 1
    wait_s=$((wait_s - 1))
done
if [ $wait_s -le 0 ]; then
    echo "apexd did not become ready, /apex left empty"
    exit 0
fi

mountpoint -q /apex || mount -t tmpfs -o mode=755,nosuid,nodev tmpfs /apex

grep " /apex/" /proc/$P/mountinfo | while read id parent dev root mp rest; do
    rel=${mp#/apex/}
    case "$rel" in */*) continue;; esac
    mountpoint -q "$mp" && continue
    src=$(echo "$rest" | sed 's/.* - [^ ]* \([^ ]*\) .*/\1/')
    if [ "$root" != "/" ] || [ ! -b "/proc/$P/root$src" ]; then
        echo "skipping $mp: $src is not a whole block device"
        continue
    fi
    mkdir -p "$mp"
    mount -o ro,nodev,nosuid "/proc/$P/root$src" "$mp" || echo "could not mount $mp"
done
exit 0
