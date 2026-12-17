#!/bin/sh
# Called by udev with a partition name such as modem_b. Prints the name without its slot
# suffix (modem) when the partition belongs to the slot we booted from, and fails otherwise,
# so the generated mount units that use plain names find the active slot's partitions.
name="$1"
case "$name" in
    *_a|*_b) ;;
    *) exit 1 ;;
esac
suffix=$(sed -n 's/.*androidboot\.slot_suffix *= *"\{0,1\}\(_[ab]\).*/\1/p' /proc/bootconfig 2>/dev/null | head -n 1)
[ -n "$suffix" ] || suffix=$(sed -n 's/.*androidboot\.slot_suffix=\(_[ab]\).*/\1/p' /proc/cmdline | head -n 1)
[ -n "$suffix" ] || exit 1
case "$name" in
    *"$suffix") echo "${name%"$suffix"}" ;;
    *) exit 1 ;;
esac
