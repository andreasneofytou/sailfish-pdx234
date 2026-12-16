# Sailfish OS for the Sony Xperia 1 V (pdx234)

Community port of Sailfish OS to the Xperia 1 V (XQ-DQ54, Snapdragon 8 Gen 2 "kalama",
Sony platform "Yodo"), following the [HADK](https://hadk.sailfishos.org/).

## Decisions

| Item | Choice | Why |
|---|---|---|
| Android base | LineageOS 23.2 (Android 16) via `mer-hybris/android` branch `hybris-23.2` | Most actively maintained hybris base (commits in Dec 2026); LineageOS has an official pdx234 tree |
| Kernel | `LineageOS/android_kernel_sony_sm8550` (lineage-23.2), built from source | Lets us enable the kernel options Sailfish needs |
| Vendor blobs | TheMuppets `proprietary_vendor_sony_pdx234` / `sm8550-common` | Same as LineageOS builds |
| Phone firmware | Sony stock Android 15, 67.2.A.3.178 (already on the phone under LineageOS 24) | Required by LineageOS pdx234 |
| Port arch | aarch64 | |

## Layout

- `hadk.env`: HADK environment, copied to `~/.hadk.env`
- `local_manifests/pdx234.xml`: device repos plus libhybris (compat layers), copied to `$ANDROID_ROOT/.repo/local_manifests/`
- `scripts/install-platform-sdk.sh`: installs the Platform SDK and Ubuntu HABUILD chroots (needs sudo, run it in a real terminal)
- `kernel/sailfish.config`: Sailfish kernel options on top of the LineageOS config
- `scripts/apply-local-changes.sh`: copies our changes into `~/hadk` and applies `patches/`; rerun after every `repo sync`
- `scripts/build-hal.sh`: builds hybris-hal and droidmedia on the host with `~/.hadk.env` loaded
- `patches/hybris-boot/`: pdx234 mount point fixups for hybris-boot
- `patches/droidmedia/`: upstream Android 16 QPR2 support (branch `android16-qpr2`, commit 7599d8b) on top of master
- `partitions-pdx234.txt`: partition name to block device map read from the phone (2026-12-16)

Outside this repo:

- `~/hadk`: Android source tree (`ANDROID_ROOT`), shallow `repo` checkout
- `/srv/sailfishos/sdks/{sfossdk,ubuntu}`: Platform SDK and HABUILD chroots
- `~/hadk-downloads`: SDK tarballs

## Status

- [x] Bootloader unlocked (phone currently runs LineageOS 24 nightly)
- [x] Android source initialised (`repo init -b hybris-23.2 --depth=1`)
- [x] Android source synced (118 GB, 2026-12-16)
- [x] Platform SDK (Sailfish OS 5.1.0.11) and HABUILD installed in /srv/sailfishos
- [x] Kernel config passes `hybris/mer-kernel-check`: 0 errors (`kernel/sailfish.config`)
- [ ] Tools inside the Platform SDK (`android-tools-hadk kmod createrepo_c`)
- [x] hybris-patches applied (`hybris-patches/apply-patches.sh --mb`, 72 patches)
- [x] `make hybris-hal droidmedia` (built on the Fedora host with `scripts/build-hal.sh`, 2026-12-16)
- [ ] hybris-boot image reaches a telnet shell. Findings so far (2026-12-16, slot B):
  - Kernel boots and runs the hybris init script; all vendor_boot modules load fine (proved with a
    `busybox poweroff -f` canary at script start and after `load_kernel_modules`, cable unplugged:
    with USB plugged in, the charger wakes the phone again, so the result only shows unplugged).
  - pstore/ramoops does not survive on this phone, not even a sysrq panic on LineageOS (it lands in
    recovery). Do not rely on it for logs.
  - No USB gadget: GKI leaves `CONFIG_USB_CONFIGFS_RNDIS` off, and hybris-boot uses RNDIS. Enabled
    in `kernel/sailfish.config`; testing that next.
  - Unexplained: on slot B the phone resets about every 75 s.
- [ ] droid-hal packages, droid-configs, rootfs image
- [ ] Display / GPU, touch, then modem, audio, sensors, wifi, bluetooth, camera

## Notes

- `git-lfs` is not installed on the build host. LineageOS uses LFS only for a few prebuilts
  (WebView and similar) that the hybris HAL build does not need; install it if a build step complains.
- Fedora runs SELinux; if `sdk-chroot` misbehaves, check `ausearch -m avc -ts recent` first.
- Build memory: Soong's analysis step peaks around 26 GB RAM. On this 30 GB machine it needs the
  32 GB swap file at `/var/swap/swapfile` (btrfs `mkswapfile`, priority 10, below zram). It is not in
  fstab, so after a reboot: `sudo swapon --priority 10 /var/swap/swapfile`.
- Host packages needed on Fedora: `libxcrypt-compat` (LineageOS's prebuilt perl links `libcrypt.so.1`,
  used by the kernel build).
- Flashing on this phone:
  - `fastboot boot` is no use: `hybris-boot.img` holds only the kernel; the hybris init is in
    `hybris-init_boot.img` and the first-stage modules are in `vendor_boot.img`. Test on slot B:
    `boot_b`, `init_boot_b`, `vendor_boot_b`, `dtbo_b`, then `fastboot set_active b`.
  - The bootloader refuses `init_boot_b` ("Command not authenticated"): flash it from fastbootd
    (`fastboot reboot fastboot`).
  - fastbootd fails with USB "Protocol error" through a hub; plug straight into the PC.
  - A failing slot B falls back to slot A by itself after 7 tries (about 8 to 9 minutes;
    `fastboot getvar slot-retry-count:b`), with no button presses. Leave it alone so RAM, and
    with it pstore, survives.
  - Back to LineageOS by hand: force off with Power + Volume Up (about 10 s, three vibrations), then hold
    Volume Up while plugging in USB (blue light = fastboot), `fastboot set_active a`, `fastboot reboot`.
