#!/usr/bin/env python3
"""Turn the rootfs archive made by `sdk-build.sh mic` into an ext4 image for `fastboot flash userdata`.

Usage: make-userdata-image.py ROOTFS.tar.bz2 OUTPUT.img [SIZE, default 6G]

Runs on the PC without root: the files are unpacked as the calling user, mke2fs copies them into
the image, and debugfs then writes the owners, modes and device nodes from the archive into it.
Every entry is read back and compared with the archive before the image gets its final name.

hybris-boot looks for Sailfish in /.stowaways/sailfishos on userdata. The image is small;
droid-grow-data.service grows it to the whole partition on the first start.
"""
import os
import shutil
import stat
import subprocess
import sys
import tarfile
import tempfile

PREFIX = "/.stowaways/sailfishos"
# Only features that both the phone's kernel (5.15) and its e2fsprogs know.
FEATURES = "^metadata_csum,^metadata_csum_seed,^orphan_file,64bit,resize_inode"
KINDS = {tarfile.DIRTYPE: stat.S_IFDIR, tarfile.SYMTYPE: stat.S_IFLNK,
         tarfile.CHRTYPE: stat.S_IFCHR, tarfile.BLKTYPE: stat.S_IFBLK,
         tarfile.FIFOTYPE: stat.S_IFIFO}


def quoted(path):
    if '"' in path or "\n" in path:
        sys.exit(f"Cannot handle this file name: {path!r}")
    return f'"{path}"'


def unpack(source, top):
    """Unpack everything except device nodes. Returns {path: (mode, uid, gid, size, device)}."""
    entries, links, dirs = {}, [], []
    root = top + PREFIX
    os.makedirs(root)
    with tarfile.open(source, "r|*") as archive:
        for m in archive:
            name = os.path.normpath("/" + m.name.lstrip("/"))
            path = PREFIX if name == "/" else PREFIX + name
            target = top + path
            if os.path.realpath(os.path.dirname(target)) != os.path.dirname(target):
                sys.exit(f"The archive writes through a symlink: {m.name}")
            if m.islnk():
                first = PREFIX + os.path.normpath("/" + m.linkname.lstrip("/"))
                os.link(top + first, target, follow_symlinks=False)
                links.append((path, first))
                continue
            entries[path] = (KINDS.get(m.type, stat.S_IFREG) | m.mode, m.uid, m.gid,
                             m.size if m.isreg() else None,
                             (m.devmajor, m.devminor) if m.isdev() and not m.isfifo() else None)
            if m.isdir():
                os.makedirs(target, exist_ok=True)
                dirs.append((target, m.mtime))
            elif m.issym():
                os.symlink(m.linkname, target)
                os.utime(target, (m.mtime, m.mtime), follow_symlinks=False)
            elif m.isreg():
                with open(target, "wb") as out:
                    shutil.copyfileobj(archive.extractfile(m), out, 1 << 20)
                os.utime(target, (m.mtime, m.mtime))
            elif not m.isdev() or m.isfifo():
                sys.exit(f"Unexpected kind of entry: {m.name}")
    for path, mtime in reversed(dirs):
        os.utime(path, (mtime, mtime))
    for path, first in links:
        entries[path] = entries[first]
    return entries


def debugfs(image, commands, write=False):
    result = subprocess.run(["debugfs", *(["-w"] if write else []), "-f", "-", image],
                            input="\n".join(commands) + "\n", capture_output=True, text=True,
                            check=True)
    errors = [l for l in result.stderr.splitlines() if not l.startswith("debugfs 1.")]
    if errors:
        sys.exit("debugfs: " + "\n".join(errors[:10]))
    return result.stdout


def listing(image, directories):
    """Read the image back: {path: (mode, uid, gid, size)}."""
    found, current = {}, None
    for line in debugfs(image, [f"ls -p {quoted(d)}" for d in directories]).splitlines():
        if line.startswith("debugfs: ls -p "):
            current = line[len("debugfs: ls -p "):].strip('"').rstrip("/")
        elif line.startswith("/"):
            _, inode, mode, uid, gid, name, size, _ = line.split("/")
            if inode != "0" and name not in (".", ".."):
                found[f"{current}/{name}"] = (int(mode, 8), int(uid), int(gid), size)
    return found


def main():
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    source, output = sys.argv[1], os.path.abspath(sys.argv[2])
    size = sys.argv[3] if len(sys.argv) == 4 else "6G"
    partial = output + ".partial"
    if os.path.exists(partial):
        os.unlink(partial)
    with tempfile.TemporaryDirectory(prefix="rootfs.", dir=os.path.dirname(output)) as top:
        entries = unpack(source, top)
        subprocess.run(["mke2fs", "-q", "-t", "ext4", "-b", "4096", "-L", "userdata",
                        "-O", FEATURES, "-E", "root_owner=0:0", "-d", top, partial, size],
                       check=True)

    entries["/.stowaways"] = (stat.S_IFDIR | 0o755, 0, 0, None, None)
    entries.setdefault(PREFIX, (stat.S_IFDIR | 0o755, 0, 0, None, None))
    commands = []
    for path, (mode, uid, gid, _, device) in entries.items():
        q = quoted(path)
        if device:
            kind = "c" if stat.S_ISCHR(mode) else "b"
            commands += [f"cd {quoted(os.path.dirname(path))}",
                         f"mknod {quoted(os.path.basename(path))} {kind} {device[0]} {device[1]}"]
        commands += [f"sif {q} mode 0{mode:o}", f"sif {q} uid {uid}", f"sif {q} gid {gid}"]
    debugfs(partial, commands, write=True)

    found = listing(partial, ["/"] + [p for p, e in entries.items() if stat.S_ISDIR(e[0])])
    found.pop("/lost+found", None)
    wrong = sorted(set(found) ^ set(entries))
    for path, (mode, uid, gid, length, _) in entries.items():
        if path in found and (found[path][:3] != (mode, uid, gid)
                              or length is not None and found[path][3] != str(length)):
            wrong.append(f"{path}: {found[path]} instead of {(oct(mode), uid, gid, length)}")
    if wrong:
        sys.exit(f"{len(wrong)} entries differ from the archive:\n" + "\n".join(wrong[:20]))
    subprocess.run(["e2fsck", "-fn", partial], check=True)
    os.replace(partial, output)
    print(f"{output}: {len(entries)} entries, all as in the archive")


if __name__ == "__main__":
    main()
