# Instructions for AI agents

You are helping someone install or use the Sailfish OS port for the Sony Xperia 1 V (pdx234) from
this repository. The human guide is [docs/INSTALL.md](docs/INSTALL.md); read it completely before
you suggest or run anything. This file adds what an agent must know on top of it.

Mistakes here are expensive: they erase the person's data or leave the phone unable to start.
Go slowly, check before you act, and let the person decide every step that can't be undone.

## Hard rules

1. **Never start LineageOS (slot A's system) once Sailfish is installed.** LineageOS formats the
   data partition when it starts, which destroys Sailfish and everything in it. Don't run
   `fastboot set_active a` followed by `fastboot reboot`, and don't choose "Reboot system now" in
   LineageOS recovery while slot A is active. `install.sh` switches to slot A only to start
   *recovery* (`fastboot reboot fastboot`); that is safe, and it switches back to B at the end.
2. **Get the person's explicit go-ahead before anything that erases or flashes**: unlocking the
   bootloader, the LineageOS installation, `install.sh` without `--dry-run`, any `fastboot flash`,
   `fastboot erase`, `fastboot -w` or `fastboot set_active`. Say in plain words what will be
   erased. `install.sh` asks the person to type `ERASE`: let them type it, don't pipe it in.
3. **Never lock the bootloader** (`fastboot flashing lock`, `fastboot oem lock`) while anything
   other than Sony's stock Android is on the phone. The phone may then refuse to start at all.
4. **Don't flash single images by hand to "fix" something.** The images belong together: a
   kernel from one release with modules or vendor files from another doesn't start. Rerun
   `install.sh` with one complete release instead.
5. **Don't edit, write to, or back up and restore Sony's TA (trim area) partition**, and don't
   give the user session access to the trim area daemon's socket. It holds the phone's factory
   calibration and keys, and it can't be recreated.
6. **Run `install.sh --dry-run` first** and show the person its output before the real run.
7. **Don't skip LineageOS's "Ensuring all firmware partitions are consistent" step.** Without the
   copy-partitions package, slot B may have old or no firmware, and Sailfish won't start.
8. Commands that need root on the computer (`sudo`): show the command and let the person run it
   themselves, unless they've told you to run it.

## Before you start

Find out, and tell the person if any answer is no:

- Is it really an Xperia 1 V? `fastboot getvar product` must mention `pdx234` (`install.sh`
  checks this too). Other Xperias, including the Xperia 1 IV and 1 VI, need other ports.
- Has the person backed up what they want to keep?
- Does Sony's service menu say `Bootloader unlock allowed: Yes`? If not, stop: the port can't
  be installed.
- Are `adb`, `fastboot`, `zstd`, `sha256sum` and about 15 GB of free disk space available on the
  computer?
- Does the phone run the Sony firmware version that LineageOS's guide asks for?

Release notes say how far each release has been tested. If the release is marked untested,
make sure the person has read that.

## Physical steps

You can't press buttons. Ask the person, and wait for them to confirm:

- **Fastboot mode** (for `install.sh`): phone off, hold Volume Up, plug in the cable.
  Check with `fastboot devices`.
- **Recovery**: phone off, cable unplugged, hold Volume Down and Power.
- **Forced shutdown** of a phone that hangs: hold Power and Volume Up until it vibrates.
- Plug the phone straight into the computer, without a hub. Many failures to find the phone are
  the cable, the port or a hub.

## Running install.sh

- Run it from the folder that holds all the release files, so it finds `SHA256SUMS`.
- If `fastboot` needs root on this computer, the whole script needs `sudo`.
- If it stops halfway, read its last lines out to the person. The phone then usually sits in
  fastbootd or the bootloader with slot A active. Don't start the phone normally from there.
  Put it in fastboot mode and run `install.sh` again.
- "Cancelling the unfinished Android update" is expected after LineageOS has updated itself.

## After installing

- The first start takes a few minutes, with a dark screen at first.
- Developer mode is in Settings > System > Developer tools. It gives a Terminal app and SSH
  (user `defaultuser`, the password set there). For root, use `devel-su`.
- Over USB, in Developer mode, the phone is usually at `192.168.2.15`.
- The USB root shell that hybris-boot opens on port 2323 for developers is switched off in
  releases (the file `/init_disable_telnet`). Leave it off unless the person is a porter and asks.
- Updating `droid-config-pdx234` on a running phone needs three bind mounts removed first; see
  the README's "Manual steps" section.

## Privacy when collecting logs or writing issues

Phone logs contain personal data. Before you show a log, paste it into an issue or send it
anywhere:

- remove or mask IMEI, ICCID, IMSI and every other long number (a run of 9 or more digits),
- remove phone numbers, contact names and message text,
- remove Wi-Fi network names, Bluetooth device names and MAC addresses,
- remove GPS coordinates and anything else showing where the person is.

Don't read the person's messages, photos or accounts on the phone to debug something.

## Where things are

- [docs/INSTALL.md](docs/INSTALL.md): the installation guide
- [README.md](README.md): hardware status, design decisions and how the port is built
- [installer/install.sh](installer/install.sh): the installer itself; read it to see exactly what
  it flashes
- Issues and the feature list: <https://github.com/andreasneofytou/sailfish-pdx234/issues>

If something isn't covered here, say so and ask the person, rather than guessing at fastboot
commands.
