#!/bin/sh
# Wait until the Android partitions are mounted. The device-mapper nodes for the dynamic
# partitions reach systemd long after local-fs.target, so their mount jobs at boot fail and a
# unit that hard-requires them is skipped. Instead, keep asking systemd to mount them.
MOUNTS="/system /system_ext /product /vendor /odm /vendor_dlkm /system_dlkm /vendor/firmware_mnt /vendor/dsp /vendor/bt_firmware"
i=0
while [ $i -lt 180 ]; do
    missing=""
    for m in $MOUNTS; do
        grep -q " $m " /proc/mounts || missing="$missing $m"
    done
    [ -z "$missing" ] && { echo "Android partitions mounted after ${i}s"; exit 0; }
    for m in $missing; do
        systemctl start --no-block "$(systemd-escape -p --suffix=mount "$m")" 2>/dev/null
    done
    sleep 1
    i=$((i + 1))
done
echo "Still not mounted after ${i}s:$missing"
exit 0
