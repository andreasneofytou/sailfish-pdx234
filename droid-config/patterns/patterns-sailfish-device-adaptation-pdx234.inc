# Feel free to disable non-critical HA parts during devel by commenting lines out
# Generated in hadk by executing: rpm/dhd/helpers/add_new_device.sh

%package -n patterns-sailfish-device-adaptation-pdx234
Summary: Jolla HW Adaptation pdx234
Requires: droid-hal-pdx234
Requires: droid-hal-pdx234-img-boot
Requires: droid-hal-pdx234-kernel-modules
Requires: droid-config-pdx234-sailfish
Requires: droid-config-pdx234-pulseaudio-settings
Requires: droid-config-pdx234-policy-settings
Requires: droid-config-pdx234-preinit-plugin
Requires: droid-config-pdx234-flashing
Requires: droid-config-pdx234-bluez5
Requires: bluebinder

# Telephony
Requires: ofono-binder-plugin
# Mobile data: netmgrd does not start without a netd service
Requires: droid-netd-stub
Requires: droid-hal-version-pdx234

# Hybris packages
Requires: libhybris-libEGL
Requires: libhybris-libGLESv2
Requires: libhybris-libwayland-egl

# Sensors
Requires: hybris-libsensorfw-qt5

# Vibra
Requires: ngfd-plugin-native-vibrator
Requires: libngf-qt5-qtfeedback

# Needed for /dev/touchscreen symlink
Requires: qt5-plugin-generic-evdev

Requires: pulseaudio-modules-droid
Requires: pulseaudio-modules-droid-hidl

# The -dummy-af is needed for newer devices that run the main
# audiosystem-passthrough in qti mode (e.g. >=Android 9 Qualcomm),
# to fix non-responding Camera app and/or voice during a phone call:
#Requires: audiosystem-passthrough-dummy-af

# for audio recording to work:
Requires: qt5-qtmultimedia-plugin-mediaservice-gstmediacapture

# These need to be per-device due to differing backends (fbdev, eglfs, hwc, ..?)
Requires: qt5-qtwayland-wayland_egl
Requires: qt5-qpa-hwcomposer-plugin
Requires: qtscenegraph-adaptation

# For hybris devices with droidmedia, see HADK pdf for more information
Requires: gstreamer1.0-droid >= 0.20260902.0
# Camera and video calls in the browser, built to match droidmedia as well
Requires: gecko-camera-droid-plugin >= 0.2.0
Obsoletes: gmp-droid

# This is needed for notification LEDs
Requires: mce-plugin-libhybris

# USB mode controller
Requires: usb-moded

# hammerhead, grouper, and maguro use this in scripts, so include for all
Requires: rfkill

# enable device lock and allow to select untrusted software
# with fingerprint support; replaces the plain encsfa packages
Requires: sailfish-devicelock-fpd
Obsoletes: jolla-devicelock-daemon-encsfa
Obsoletes: jolla-devicelock-plugin-encsfa

# Fingerprint reader. The slave needs the HIDL 2.1 service from the vendor overrides
Requires: sailfish-fpd
Requires: sailfish-fpd-slave-binder

# Enable home encryption
#Requires: sailfish-device-encryption

# For GPS
Requires: geoclue-provider-hybris

# For FM radio on some QCOM devices
#Requires: qt5-qtmultimedia-plugin-mediaservice-irisradio
#Requires: jolla-mediaplayer-radio

# NFC support
# 1. binder plugin requires Android 8 or a newer base
# 2. pn54x plugin talks directly to pn54x driver
# These plugins are mutually exclusive, you need to pick one:
Requires: nfcd-binder-plugin
#Requires: nfcd-pn54x-plugin

%description -n patterns-sailfish-device-adaptation-pdx234
Pattern with packages for pdx234 HW Adaptation

%files -n patterns-sailfish-device-adaptation-pdx234
