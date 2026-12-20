#!/bin/sh
# The installer flashes userdata as a small ext4 image. Grow it to the whole partition on the
# first start. ext4 can do this while it is mounted.
DONE=/var/lib/misc/droid-grow-data.done
dev=$(awk '$2 == "/" && $1 ~ "^/dev/" { print $1; exit }' /proc/mounts)
if [ ! -b "$dev" ]; then
    echo "No block device for / found"
    exit 1
fi
/sbin/resize2fs "$dev" || exit 1
mkdir -p "${DONE%/*}" && touch "$DONE"
