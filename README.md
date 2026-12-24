# Sailfish OS for the Sony Xperia 1 V (pdx234)

Community port of Sailfish OS to the Xperia 1 V (XQ-DQ54, Snapdragon 8 Gen 2 "kalama",
Sony platform "Yodo"), following the [HADK](https://hadk.sailfishos.org/).

> **Work in progress.** Installing it erases the phone, and it comes with no guarantees. To install
> it, follow **[docs/INSTALL.md](docs/INSTALL.md)**. Using an AI agent to help? Give it
> **[AGENTS.md](AGENTS.md)** first. Each release's notes say how far it has been tested. What changed between releases: [CHANGELOG.md](CHANGELOG.md).

## Hardware status (2026-12-20)

Short checklist of all features, kept up to date: [feature list](https://github.com/andreasneofytou/sailfish-pdx234/issues/1).

Checked on the test phone against every component the Xperia 1 V has.

### Works

| Hardware | Notes |
|---|---|
| Boot (slot B), USB networking, telnet debug shell | boots on its own, no computer needed |
| Android's init and vendor services, without SELinux | |
| Display, GPU, touch screen | lock screen, home screen, first-time setup. Interface scale 2.0 by default (the panel is 4K but the interface renders at 1096x2560); Settings > Look and feel > Display scaling changes it from 1.5 to 2.5 (2026-12-24) |
| Power and volume buttons | |
| Wi-Fi | connects automatically after boot |
| Loudspeaker | music plays; the amplifiers' speaker protection uses the factory calibration from Sony's trim area (2026-12-19) |
| Charging and battery level | 500 mA from a computer; battery indicator shown |
| Back cameras | main and ultra-wide lens, switched with the 1 and 0.7 buttons in the Camera app (2026-12-18). Sony exposes main, ultra-wide and telephoto as one logical camera and the camera API that Sailfish uses has no zoom below 1x, so `patches/droidmedia/0002` and `patches/frameworks-av/` add the wide lens as an extra camera at the lowest zoom ratio (0.68). The telephoto lens has no button of its own; whether zooming in reaches it is not checked |
| Sensors | accelerometer, gyroscope, magnetometer/compass, light, proximity and screen orientation all deliver readings; auto-rotation works. Needs the sensorfw 0.15.3 hybris package (`scripts/sdk-build.sh sensors`): Android 16's sensor HAL is AIDL only, the stock 0.15.1 only speaks HIDL |
| Bluetooth | works, tested with a paired device (2026-12-18); file transfer not tested yet. Needs the patched bluebinder (`scripts/sdk-build.sh bluetooth`): the firmware claims support for a command it rejects, and the kernel then drops the adapter |
| GPS | tested outdoors (2026-12-18): 4 to 5 m accuracy, up to 54 satellites visible. Works with the stock `geoclue-provider-hybris-binder` 0.3.0, which already speaks the AIDL interface. The first fix without assistance data needs a clear view of the sky |
| USB file transfer (MTP) | copying files in both directions works with a Linux PC (2026-12-18). Choose it in Settings > Connectivity > USB and unlock the phone; it can't be started while the phone is locked. If the phone was started with the cable plugged in, it stays on the debug network until the cable is replugged. Set up by `droid-config/sparse/etc/usb-moded/30-pdx234.ini` |
| NFC | reads cards (an ISO-DEP card was detected as Type 4A and stayed connected, 2026-12-19). On while the screen is on, switched in Settings. Type 3 (FeliCa) tags, for example in Sony headsets, are detected but nfcd has no support for them. Needs the patched libncicore and nfcd-binder-plugin (`scripts/sdk-build.sh nfc`) |
| Fingerprint reader | works (2026-12-20): fingers are added in Settings and unlock the phone. `sailfish-fpd-slave-binder` only speaks HIDL 2.1, so AOSP's 2.1 service is mounted over LineageOS's AIDL one (`overrides/`, `patches/syspart-interfaces-fingerprint-2.1-static.patch`) |
| Front camera | works (2026-12-20) |
| Video recording and playback | works with sound, front and back cameras (2026-12-20). Needs gst-droid 0.20260902 or newer (`scripts/sdk-build.sh gstdroid`): droidmedia changed the layout of its codec structures on 2026-09-02, and with the older gst-droid in Sailfish OS 5.1.0.11 the AAC decoder never gets its codec data, so videos fail with "could not load the video". The browser's `gecko-camera-droid-plugin` uses the same structures and is not rebuilt yet, so video calls in the browser may have the same problem |

### Partly working

| Hardware | State |
|---|---|
| Mobile network (calls, SMS, data) | ofono finds both modems (`ofono-binder-plugin` with `InterfaceType=aidl` and `Device=/dev/binder`); registers on LTE about 90 s after power-on and SMS works (2026-12-18); calls have sound in both directions (loudspeaker too, but PulseAudio crashed once when it was switched on right after dialing; not reproduced. Its two crashes at every startup are fixed, they came from restarting the ADSP underneath it) and mobile data works. Data needs `packages/droid-netd-stub` (`scripts/sdk-build.sh netd`): the modem software waits for Android's netd, which can't run next to connman. Call audio needs the patched audiosystem-passthrough (`scripts/sdk-build.sh callaudio`): the radio only offers the AIDL version of the interface. The eSIM slot is disabled (an empty eSIM blocked the lock screen) |

### Present but not tested yet

| Hardware | What is there |
|---|---|
| Flashlight | LED nodes `led:torch_0` to `led:torch_3` |
| Microphone | `source.primary_input` in PulseAudio |
| Earpiece, headphone jack | jack detected as an input device |
| Vibration | Android vibrator service and the ngfd vibrator plugin |
| microSD card | slot detected, no card inserted |
| Camera button | listed among the hardware keys |

## Manual steps still needed

None on the test phone since 2026-12-17: it boots to a working home screen with sound, Wi-Fi,
charging and the main camera on its own, and everything it runs comes from the `droid-hal-pdx234`
and `droid-config-pdx234` packages (droid-config 1-202612172010) and the boot images built from
this repository.

Known problem when updating `droid-config-pdx234` on a running phone: `droid-android-etc.service`
bind-mounts Android's `cgroups.json`, `task_profiles.json` and `task_profiles` over the files of
the same names in `/etc`, and rpm then fails with "rename failed - Device or resource busy".
Until this is fixed, unmount the three files first:
`umount /etc/cgroups.json /etc/task_profiles.json /etc/task_profiles`, install, and reboot.

## Installing

People installing a release: see [docs/INSTALL.md](docs/INSTALL.md). In short, LineageOS first
(for its recovery and firmware in slot A), then `install.sh` from a release puts Sailfish in slot B.
LineageOS in slot A must not be started afterwards, it would erase Sailfish's data.

Making a release from source:

1. `sfossdk bash scripts/sdk-build.sh mic` builds the Sailfish root filesystem archive.
2. `scripts/make-installer.sh ROOTFS.tar.bz2` collects the images in one folder (about 9 GB), with
   `install.sh` and checksums. It warns when an image differs from the ones running on the test phone
   (`installer/tested-images.sha256`). `./install.sh` in that folder installs it; `--dry-run` only
   prints the commands.
3. `scripts/make-release.sh INSTALLER_FOLDER` makes the download from it: it switches off
   hybris-boot's password-less root shell over USB (port 2323) by adding `/init_disable_telnet`, and
   compresses every image with zstd, each file under GitHub's 2 GiB limit. `install.sh` unpacks them.
   Upload every file in the output folder to a GitHub release.

The zip that `mic` also makes is of no use here: it flashes `boot` only, and this phone has its init
in `init_boot` and its Android partitions in `super`.

## Decisions

| Item | Choice | Why |
|---|---|---|
| Android base | LineageOS 23.2 (Android 16) via `mer-hybris/android` branch `hybris-23.2` | Most actively maintained hybris base (commits in Dec 2026); LineageOS has an official pdx234 tree |
| Kernel | `LineageOS/android_kernel_sony_sm8550` (lineage-23.2), built from source | Lets us enable the kernel options Sailfish needs |
| Vendor blobs | TheMuppets `proprietary_vendor_sony_pdx234` / `sm8550-common` | Same as LineageOS builds |
| Phone firmware | Sony stock Android 15, 67.2.A.3.178 (already on the phone under LineageOS 24) | Required by LineageOS pdx234 |
| Port arch | aarch64 | |

## Layout

- `installer/`: `install.sh` and the checksums of the images that run on the test phone
- `scripts/make-userdata-image.py`: turns the root filesystem archive into an ext4 image without root.
  `droid-grow-data.service` grows it to the whole partition on the first start
- `scripts/make-installer.sh`: collects the installer folder
- `scripts/make-release.sh`: turns the installer folder into compressed files for a public download
- `docs/INSTALL.md`: installation guide for people, `AGENTS.md`: rules for AI agents helping them
- `hadk.env`: HADK environment, copied to `~/.hadk.env`
- `local_manifests/pdx234.xml`: device repos plus libhybris (compat layers), copied to `$ANDROID_ROOT/.repo/local_manifests/`
- `scripts/install-platform-sdk.sh`: installs the Platform SDK and Ubuntu HABUILD chroots (needs sudo, run it in a real terminal)
- `kernel/sailfish.config`: Sailfish kernel options on top of the LineageOS config
- `scripts/apply-local-changes.sh`: copies our changes into `~/hadk` and applies `patches/`; rerun after every `repo sync`
- `scripts/build-hal.sh`: builds hybris-hal and droidmedia on the host with `~/.hadk.env` loaded
- `patches/hybris-boot/`: pdx234 mount point fixups for hybris-boot
- `packages/libmiscta-readonly/`: stand-in for Sony's `libmiscta.so` inside PulseAudio. It serves the
  loudspeaker calibration that `speaker-calibration.py` copies at start-up, so that the user session
  needs no access to the trim area daemon, which also accepts writes. `build.sh` puts the library into
  droid-config
- `packages/droid-netd-stub/`: stands in for Android's netd so that the modem data stack starts
- `patches/libncicore/`: no active polling in reader mode, the SN220 rejects it (upstream pull request
  46, merged after the version in Sailfish OS 5.1.0.11)
- `patches/nfcd-binder-plugin/`: start-up order fix (upstream pull request 22, not merged) and the calls
  that the HIDL HAL needs. Qualcomm's NXP HAL asks TrustZone for permission only while it handles
  `getConfig_1_2()`; without that call `open()` reports success and the chip never starts
- `patches/audiosystem-passthrough/`: call audio through the AIDL IQcRilAudio service
- `patches/gecko-camera/`: browser video uses the row length that droidmedia reports instead of guessing it
- `patches/bluebinder/`: lets bluebinder hide commands the Bluetooth firmware wrongly claims to support
- `patches/droidmedia/`: upstream Android 16 QPR2 support (branch `android16-qpr2`, commit 7599d8b) on top of master; the second patch lists the ultra-wide lens as an extra camera
- `patches/frameworks-av/`: camera service support for opening a logical camera below 1x zoom, used by that droidmedia patch
- `droid-config/`: the `droid-config-pdx234` packaging (patterns, spec, and the `sparse/` files
  installed on the phone: systemd units, udev rules and the Android init overrides). It goes to
  `$ANDROID_ROOT/hybris/droid-configs`, with
  [mer-hybris/droid-hal-configs](https://github.com/mer-hybris/droid-hal-configs) checked out as its
  `droid-configs-device` submodule
- `patches/system-core/`, `patches/system-apex/`: hybris init and apexd changes for running Android's
  init under systemd without SELinux
- `patches/syspart-*.patch`: changes to the LineageOS system partition build (service managers
  without SELinux, BPF loader, no WebView, HIDL fingerprint service), applied by `scripts/build-syspart.sh`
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
- [x] hybris-boot reaches the telnet debug shell over USB (2026-12-16, slot B, images in
  `~/hadk-images/v9-clean`). What it took:
  - `CONFIG_USB_CONFIGFS_RNDIS=y` (GKI leaves RNDIS off; hybris-boot's gadget uses it).
  - Starting the ADSP/CDSP in the initramfs (`patches/hybris-boot/0002`): USB-C role detection runs
    on the ADSP, and without it the phone also resets itself about 62 s after boot.
  - Debugging notes: pstore/ramoops never survives on this phone. What worked: `busybox poweroff -f`
    canaries (cable unplugged, or the charger wakes the phone), then a logger in the init script that
    copied logs into unused space of `boot_b` at 64 MiB, read back from LineageOS with `dd`.
- [ ] Userdata: LineageOS uses metadata encryption on `userdata` (sda96), so hybris-boot cannot mount
  it. Installing Sailfish there means formatting it, which wipes LineageOS's data. Decision pending.
- [x] Packaging in the Platform SDK (2026-12-16): `scripts/sdk-build.sh` (run with `sfossdk bash`).
  Packaging repos are local git repos in `~/hadk/rpm`, `~/hadk/hybris/droid-configs` and
  `~/hadk/hybris/droid-hal-version-pdx234`. Fixes needed: `droid_target_aarch64`, C++17 for the
  sparse image tools (`patches/dhd`), straggler files, droid-config replacing `ofono-configs-binder`.
- [x] Android's init runs the vendor services (2026-12-17): service managers and apexd without
  SELinux, Sony TA partition permissions, cgroup v2 for Android, netd, surfaceflinger, the boot
  animation and Sony's iddd replaced by inert stubs (`droid-config/sparse/usr/libexec/droid-hybris/`)
- [x] Display, GPU and touch: lipstick on screen (2026-12-17)
- [x] Firmware partitions mounted (`modem`, `dsp`, `bluetooth` resolve to the booted slot through a
  udev rule), Wi-Fi up with the kernel's `wlan0` name kept (2026-12-17)
- [x] Audio (2026-12-17): Android's audioserver and audio HAL service are inert, so PulseAudio
  alone drives the PAL/AGM stack; PulseAudio reads the vendor audio policy configuration without
  the Bluetooth LE Audio devices (pulseaudio-modules-droid 14.2.116 crashes on them);
  `droid-adsp-audio.service` restarts the ADSP once pd-mapper runs, because the ADSP that the boot
  image starts early never brings up its audio domain ("apm is not up")
- [x] Charging (2026-12-17): the USB gadget asked for 2 mA (the configfs default), so the charger
  drew nothing from a computer. `patches/hybris-boot/0003` sets 500 mA in the boot image;
  `droid-usb-maxpower.service` does it early in boot until the boot image is rebuilt
- [x] Sensors and Bluetooth discovery (2026-12-18)
- [x] ofono sees the modem (2026-12-18); registers and SMS works; calls with sound, mobile data; loudspeaker works
- [x] Wide camera (2026-12-18)
- [x] GPS (2026-12-18), no changes needed
- [x] NFC (2026-12-19): patched libncicore and nfcd-binder-plugin
- [x] Fingerprint reader (2026-12-20): AOSP HIDL 2.1 service with `sailfish-fpd` and `sailfish-devicelock-fpd`
- [x] Video playback (2026-12-20): gst-droid built to match droidmedia
- [x] One minute faster start, and the vibration motor's driver (2026-12-20): the motor and the video
  driver asked for firmware before `/vendor` was mounted. udev only runs its firmware helper after the
  driver has finished starting, so they waited out the kernel's 60 seconds, and everything behind them
  in the queue did too. `droid-dynparts.service` now mounts `/vendor` before udev loads the drivers and
  `/lib/firmware` links to `/vendor/firmware`, so the kernel finds the files itself. The home screen
  session starts 18 s after the kernel instead of about 80 s
- [x] USB file transfer (2026-12-18): usb-moded runs again, configured for the configfs gadget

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

### libhybris checkout for the middleware build

`hybris/mw/libhybris` is `mer-hybris/libhybris` (rpm spec plus upstream code as a submodule). After
`repo sync` it is shallow, detached and without the submodule, which breaks `build_packages.sh --mw`
(it runs `git pull` and reads the version from tags). Fix it once after each sync:

```
cd $ANDROID_ROOT/hybris/mw/libhybris
git fetch --unshallow --tags github
git checkout -B master github/master && git branch -u github/master
git submodule update --init --recursive
```

### Install state (2026-12-16)

- `userdata` (sda96) is plain ext4; Sailfish 5.1.0.11 is unpacked in `/.stowaways/sailfishos` on it.
  Done from the hybris-boot debug shell, using `mke2fs` taken from the image and `nc` over RNDIS,
  because the built zip would flash slot A's `boot` and expects an ext4 `userdata`.
- Slot B holds the `~/hadk-images/v9-clean` boot images. **Do not boot slot A (LineageOS) any more**:
  it would reformat `userdata`.
- The bootloader falls back to slot A when slot B's retry counter runs out while slot B is not marked
  successful. `fastboot set_active b` resets the counter. Once Android's init runs, mark the slot
  successful through the boot HAL (method 8 of `android.hardware.boot.IBootControl/default`, run with
  `service call` from inside an Android process's root); after that the phone no longer falls back.
- usb-moded's stock profiles drive the legacy `android_usb` sysfs, which GKI does not have.
  `30-pdx234.ini` names the configfs gadget instead (`configs/c.1`, `rndis.usb0`, interface `usb0`).
  When the USB controller resets, `/sys/class/net/usb0` becomes a dangling link although the
  interface works, and usb-moded then refuses to use it: `patches/usb-moded/0001` (built with
  `scripts/sdk-build.sh usbmoded`). With the cable plugged in during startup, usb-moded's rescue
  mode keeps USB networking (and telnet on port 2323) available while the phone is locked.
- Android 10+ layout: the droid mounts (`system`, `vendor`, `odm`, `vendor_dlkm`, `system_ext`,
  `product`, `system_dlkm`) live in `super`. `droid-configs` now ships `dynparts-setup.py` and
  `droid-dynparts.service`, which map the active slot's partitions to `/dev/mapper/dynpart-*`, plus
  mount drop-ins pointing at them (tested by hand on the phone).
- `super` slot B still holds LineageOS 24 (staged OTA). Sailfish needs the hybris tree's own
  `system`, `vendor`, `system_ext` and `product` images there (official Xperia guides: `make
  systemimage vendorimage`). Build started 2026-12-16 14:50, about 116k steps.

## License

The scripts, configuration and documentation in this repository are under the MIT License
(`LICENSE`). The files in `patches/` change other projects and are under those projects' licenses:
Apache 2.0 for the Android (AOSP and LineageOS) sources, GPL 2.0 for hybris-boot and the kernel.
