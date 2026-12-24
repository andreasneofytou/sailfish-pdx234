# Changelog

Releases are on the [Releases page](https://github.com/andreasneofytou/sailfish-pdx234/releases).
Every release so far is marked untested: nobody has installed a phone from one yet.

## 5.1.0.11-20261224

- Settings > Look and feel > Display scaling: choose the size of the interface (1.5 to 2.5) and
  restart the home screen from the same page. The phone locks while the home screen restarts.
- Default scale 2.0 instead of 2.5. The panel is 4K, but the interface renders at 1096 x 2560
  (about 428 ppi), where Sailfish's sizing rule gives 1.75; 2.5 drew everything too large.
- The icon sets for every offered size (1.5, 1.75, 2.0, 2.5) are installed, so icons stay sharp.

## 5.1.0.11-20261222

First public release, Sailfish OS 5.1.0.11. Display, touch, Wi-Fi, mobile data, calls and SMS,
Bluetooth, GPS, sensors, front and back cameras (with the ultra-wide lens), video recording and
playback, fingerprint reader, NFC, USB file transfer and charging work. The installer switches off
hybris-boot's password-less root shell over USB.
