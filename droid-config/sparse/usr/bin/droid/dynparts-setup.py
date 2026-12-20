#!/usr/bin/python3
# Map the current slot's Android dynamic partitions (system, vendor, ...) inside "super" to
# /dev/mapper/dynpart-<name> with dm-linear, so the droid mount units can use them.
# Reads the liblp metadata (geometry and the metadata slot of the active A/B slot).
#
# Then mount /vendor. This runs before udev loads the drivers, and some of them (vibration motor,
# video) ask for firmware from /vendor right away, get none and hold up the boot for a minute.
import os
import re
import struct
import subprocess
import sys

LP_GEOMETRY_MAGIC = 0x616C4467
LP_METADATA_MAGIC = 0x414C5030
RESERVED = 4096
GEOMETRY_SIZE = 4096


def slot_suffix():
    for path in ("/proc/bootconfig", "/proc/cmdline"):
        try:
            text = open(path).read()
        except OSError:
            continue
        m = re.search(r'androidboot\.slot_suffix\s*=\s*"?(_[ab])', text)
        if m:
            return m.group(1)
    return ""


def find_super():
    """The by-partlabel links do not exist yet, so look the partition up in sysfs."""
    for name in os.listdir("/sys/class/block"):
        with open(f"/sys/class/block/{name}/uevent") as f:
            if "PARTNAME=super" in f.read().split("\n"):
                return "/dev/" + name
    sys.exit("super: partition not found")


def mount_vendor():
    device = "/dev/mapper/dynpart-vendor"
    if os.path.ismount("/vendor") or not os.path.exists(device):
        return
    # If this fails, vendor.mount still tries again later.
    for fstype in ("erofs", "ext4"):
        if subprocess.run(["mount", "-t", fstype, "-o", "ro", device, "/vendor"],
                          stderr=subprocess.DEVNULL).returncode == 0:
            print("/vendor mounted")
            return
    print("/vendor: could not be mounted early")


def main():
    dev = find_super()
    suffix = slot_suffix()
    meta_slot = {"_a": 0, "_b": 1}.get(suffix, 0)
    with open(dev, "rb") as f:
        f.seek(RESERVED)
        geo = f.read(GEOMETRY_SIZE)
        magic, = struct.unpack_from("<I", geo)
        if magic != LP_GEOMETRY_MAGIC:
            sys.exit("super: bad geometry magic")
        max_size, slot_count, _ = struct.unpack_from("<III", geo, 40)
        f.seek(RESERVED + 2 * GEOMETRY_SIZE + meta_slot * max_size)
        meta = f.read(max_size)
    magic, _, _, header_size = struct.unpack_from("<IHHI", meta)
    if magic != LP_METADATA_MAGIC:
        sys.exit("super: bad metadata magic")
    tables = meta[header_size:]
    descs = [struct.unpack_from("<III", meta, 80 + 12 * i) for i in range(4)]
    p_off, p_num, p_size = descs[0]
    e_off, e_num, e_size = descs[1]
    extents = [struct.unpack_from("<QIQI", tables, e_off + i * e_size) for i in range(e_num)]
    for i in range(p_num):
        raw, attrs, first, count, _ = struct.unpack_from("<36sIIII", tables, p_off + i * p_size)
        name = raw.rstrip(b"\0").decode()
        if suffix and not name.endswith(suffix):
            continue
        if count == 0:
            continue
        base = name[: -len(suffix)] if suffix else name
        target = "dynpart-" + base
        if os.path.exists("/dev/mapper/" + target):
            continue
        rows, start = [], 0
        for k in range(count):
            sectors, ttype, data, _ = extents[first + k]
            if ttype != 0:  # only LP_TARGET_TYPE_LINEAR
                break
            rows.append(f"{start} {sectors} linear {dev} {data}")
            start += sectors
        else:
            # Mapped read-write so the partitions can be updated from Sailfish; the mount
            # units mount them read-only.
            subprocess.run(["dmsetup", "create", "--noudevsync", target], input="\n".join(rows) + "\n",
                           text=True, check=True)
            print(f"{target}: {start * 512 // (1024 * 1024)} MiB")
    mount_vendor()


if __name__ == "__main__":
    main()
