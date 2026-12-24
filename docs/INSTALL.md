# Installing Sailfish OS on the Sony Xperia 1 V

This guide installs the community port of Sailfish OS from this repository on a Sony Xperia 1 V
(pdx234, models XQ-DQ54 and XQ-DQ72). Using an AI agent to help you? Point it at
[AGENTS.md](../AGENTS.md) first.

> **Read this first.**
>
> - This is an unofficial community port. Jolla has nothing to do with it and gives no support for
>   it, and Sailfish OS's licence does not cover it.
> - **Installing erases everything on the phone**: apps, accounts, photos, messages. Back up first.
> - Unlocking the bootloader may affect your warranty.
> - Things go wrong when flashing phones. In the worst case the phone no longer starts until you
>   reinstall Android with Sony's or LineageOS's tools. You do this at your own risk.
> - Check the release notes for how far the release you download has been tested.

## What works

The [hardware status table in the README](../README.md#hardware-status-2026-12-20) and the
[feature list](https://github.com/andreasneofytou/sailfish-pdx234/issues/1) are kept up to date.
In short: display, touch, Wi-Fi, mobile data, calls and SMS, Bluetooth, GPS, sensors, cameras,
video, fingerprint reader, NFC, USB file transfer and charging work. Not included: Android app
support, the Jolla Store's paid extras, and anything else Jolla sells only with its own licence.

## What you need

- A Sony Xperia 1 V whose bootloader can be unlocked (see step 1).
- A computer running Linux. The install script is a bash script and has only been used on Linux.
- A USB cable. Plug the phone straight into the computer, not through a hub or a dock.
- About 15 GB of free disk space: about 3 GB for the download and 10 GB while it is unpacked.
- These programs on the computer:
  - `adb` and `fastboot` from Android's
    [SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)
    (Fedora: `sudo dnf install android-tools`, Debian and Ubuntu: `sudo apt install adb fastboot`)
  - `zstd` (Fedora: `sudo dnf install zstd`, Debian and Ubuntu: `sudo apt install zstd`)
  - `sha256sum` and `bash`, which every Linux system has
- An hour, most of it for LineageOS.

## Step 1: Unlock the bootloader and install LineageOS

Sailfish goes into the phone's second slot (slot B) and needs LineageOS's firmware and recovery in
the first one (slot A). So first install LineageOS, exactly as its official guide says:

**[LineageOS install guide for the Xperia 1 V](https://wiki.lineageos.org/devices/pdx234/install/)**

Follow all of it, in particular:

1. **Firmware.** The phone must have the Sony Android version the guide asks for. The test phone
   had Sony's Android 15 firmware 67.2.A.3.178.
2. **Unlocking the bootloader.** Sony's service menu (`*#*#7378423#*#*`, then service info,
   configuration, rooting status) must say `Bootloader unlock allowed: Yes`. If it says No, stop
   here: this phone can't be unlocked.
3. **Ensuring all firmware partitions are consistent** (the `copy-partitions` step). Don't skip
   it: Sailfish runs on the firmware in slot B, and this step puts the right firmware there.
4. Install LineageOS and start it once, to check that the phone works.

You don't need to set up LineageOS properly: Sailfish replaces it in the next step.

## Step 2: Download Sailfish

From this repository's [Releases page](https://github.com/andreasneofytou/sailfish-pdx234/releases),
download **every file** of the latest release into one empty folder:

- `install.sh`
- the images: `boot.img.zst`, `dtbo.img.zst`, `init_boot.img.zst`, `odm.img.zst`,
  `product.img.zst`, `system.img.zst`, `system_dlkm.img.zst`, `system_ext.img.zst`,
  `userdata.img.zst`, `vendor.img.zst`, `vendor_boot.img.zst`, `vendor_dlkm.img.zst`
- `SHA256SUMS` and `SHA256SUMS.download`

Then, in a terminal in that folder:

```
chmod +x install.sh
./install.sh --dry-run
```

This checks the downloads, unpacks the images (a few minutes) and prints the commands it would
run, without touching the phone. If it says a file is damaged, download that file again.

## Step 3: Install

1. Switch the phone off.
2. Hold **Volume Up** and plug in the USB cable. The phone goes into fastboot mode. Check with
   `fastboot devices`: it should list one device.
3. In the folder from step 2, run:

   ```
   ./install.sh
   ```

   On Linux you may need `sudo ./install.sh` if `fastboot devices` only works with sudo.
4. It checks that the phone is an Xperia 1 V with an unlocked bootloader, then asks you to type
   `ERASE`. After that it:
   - restarts the phone into LineageOS's recovery (fastbootd), from slot A,
   - writes Sailfish's images to slot B,
   - writes the Sailfish system into the data partition, erasing it,
   - makes slot B the one that starts, and restarts the phone.

   This takes 5 to 15 minutes. **Don't unplug the phone while it runs.** If it stops halfway, read
   what it prints and run it again from step 1 of this section.

## Step 4: First start

The first start takes a few minutes, and the screen may stay dark for a while. Then Sailfish's
first-time setup starts: language, PIN, Wi-Fi. Skip the Jolla account if you like; you
need one only for the Jolla Store.

After setup, things to know:

- Mobile network: it takes about 90 seconds after start-up before the phone registers. The eSIM
  slot is switched off.
- USB file transfer: choose it in Settings > Connectivity > USB while the phone is unlocked.
- Size of the interface: Settings > Look and feel > Display scaling. Pick a size and restart the
  home screen from that page; the phone locks while it restarts.
- Wi-Fi, Bluetooth and NFC: switched on in Settings, as usual.

## Never start slot A again

Slot A still holds LineageOS. **If LineageOS starts, it erases the data partition, and with it
Sailfish.** So:

- Don't run `fastboot set_active a` and then start the phone normally.
- If the phone ever starts LineageOS by accident, Sailfish is gone. Run `install.sh` again.

`install.sh` itself starts slot A's *recovery* (not LineageOS) to do its work. That is safe.

## Updating

Install a newer release the same way. It erases the phone again, so back up first.

## Going back to Android

Not tested yet. Reinstalling LineageOS with its official guide, from the step that installs
LineageOS from recovery, should replace Sailfish.

## Problems

| What you see | What to do |
|---|---|
| `fastboot devices` lists nothing | Another cable or USB port, no hub. On Linux, try with `sudo`, or add udev rules for Android devices. |
| `the bootloader is locked` | Step 1 is not finished. |
| `this phone calls itself ..., not pdx234` | This is not an Xperia 1 V. Stop. |
| `the phone did not come back in fastbootd` | Unplug, hold Volume Up, plug in again and run `install.sh` again. Another USB port helps. |
| `some files are damaged` | Download those files again. |
| Stays dark or restarts after installing | Give it 10 minutes. Then hold Power and Volume Up until it vibrates, enter fastboot mode and run `install.sh` again. If it still fails, open an issue. |

## Reporting problems

Open an issue at <https://github.com/andreasneofytou/sailfish-pdx234/issues> and say which release
you installed, what you did and what happened. Logs help a lot: with Developer mode on
(Settings > System > Developer tools) you can connect over SSH or open the Terminal and run
`devel-su journalctl -b > journal.txt`.

**Before you attach any log, remove your personal data**: IMEI, phone numbers, SIM numbers (ICCID,
IMSI), Wi-Fi network names, Bluetooth device names and anything showing where you are.

## Licences

The build scripts in this repository are under the licence in [LICENSE](../LICENSE). The images
contain software under many licences: Sailfish OS (open and closed parts by Jolla), LineageOS and
AOSP (mostly Apache 2.0 and GPL) and Sony's and Qualcomm's closed driver files from the stock
firmware, as LineageOS builds also do. The image contains none of the paid or licensed Jolla
packages that the
[Sailfish HADK](https://hadk.sailfishos.org/mic/) forbids in community images.
