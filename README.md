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
- `local_manifests/pdx234.xml`: device repos, copied to `$ANDROID_ROOT/.repo/local_manifests/`
- `scripts/install-platform-sdk.sh`: installs the Platform SDK and Ubuntu HABUILD chroots (needs sudo)

Outside this repo:

- `~/hadk`: Android source tree (`ANDROID_ROOT`), shallow `repo` checkout
- `/srv/sailfishos/sdks/{sfossdk,ubuntu}`: Platform SDK and HABUILD chroots
- `~/hadk-downloads`: SDK tarballs

## Status

- [x] Bootloader unlocked (phone currently runs LineageOS 24 nightly)
- [x] Android source initialised (`repo init -b hybris-23.2 --depth=1`)
- [ ] Android source synced
- [ ] Platform SDK and HABUILD installed
- [ ] Kernel config passes `hybris/mer-kernel-check`
- [ ] `make hybris-hal droidmedia`
- [ ] hybris-boot image reaches a telnet shell (tested with `fastboot boot`, nothing flashed)
- [ ] droid-hal packages, droid-configs, rootfs image
- [ ] Display / GPU, touch, then modem, audio, sensors, wifi, bluetooth, camera

## Notes

- `git-lfs` is not installed on the build host. LineageOS uses LFS only for a few prebuilts
  (WebView and similar) that the hybris HAL build does not need; install it if a build step complains.
- Fedora runs SELinux; if `sdk-chroot` misbehaves, check `ausearch -m avc -ts recent` first.
