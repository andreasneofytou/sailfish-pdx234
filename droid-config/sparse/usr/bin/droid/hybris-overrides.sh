#!/bin/sh
# Bind-mount every file under /usr/libexec/droid-hybris/overrides over the same path under /.
OV=/usr/libexec/droid-hybris/overrides
cd "$OV" || exit 0
find . -type f ! -name README | while read -r f; do
    target="/${f#./}"
    if [ ! -e "$target" ]; then
        echo "Skipping $target: it does not exist"
        continue
    fi
    grep -q " $target " /proc/mounts && continue
    mount --bind "$OV/${f#./}" "$target" && echo "Mounted $target"
done
exit 0
