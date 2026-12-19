#!/bin/sh
# The boot image starts the ADSP early (it runs USB-C role detection), long before
# Android's pd-mapper runs. The ADSP's audio protection domain then never comes up, the
# audio framework reports "apm is not up" and no sound card registers. Restarting the
# ADSP once pd-mapper runs brings the sound card up.
getprop() {
    pid=$(pidof logd | cut -d" " -f1)
    [ -n "$pid" ] && chroot /proc/$pid/root /system/bin/getprop "$1" 2>/dev/null
}
has_card() { grep -q "\[" /proc/asound/cards 2>/dev/null; }

# PulseAudio must not run while the ADSP restarts: Qualcomm's audio libraries crash it. Its user unit
# only starts once this marker exists (pulseaudio.service.d/10-droid-sound-card.conf). Sessions that
# are already up skipped it, so start it there. Runs on every way out, sound card or not.
start_pulseaudio() {
    # PulseAudio reads the calibration once, when it loads the audio library. Without it the speaker
    # protection works with generic values, so carry on if this fails.
    /usr/bin/droid/speaker-calibration.py || true
    touch /run/droid-sound-ready
    for dir in /run/user/*; do
        uid=${dir##*/}
        [ -S "$dir/bus" ] || [ -S "$dir/dbus/user_bus_socket" ] || continue
        user=$(getent passwd "$uid" | cut -d: -f1)
        [ -n "$user" ] || continue
        bus="unix:path=$dir/dbus/user_bus_socket"
        [ -S "$dir/dbus/user_bus_socket" ] || bus="unix:path=$dir/bus"
        su "$user" -s /bin/sh -c "XDG_RUNTIME_DIR=$dir DBUS_SESSION_BUS_ADDRESS=$bus systemctl --user start pulseaudio" || true
    done
}
trap start_pulseaudio EXIT

has_card && exit 0

i=0
until [ "$(getprop init.svc.vendor.pd_mapper)" = running ]; do
    i=$((i + 1)); [ $i -gt 120 ] && { echo "pd-mapper did not start"; exit 1; }
    sleep 1
done
sleep 2
has_card && exit 0

echo "No sound card, restarting the ADSP"
echo 1 > /sys/kernel/boot_adsp/ssr
i=0
until has_card; do
    i=$((i + 1)); [ $i -gt 60 ] && { echo "Sound card did not register"; exit 1; }
    sleep 1
done
echo "Sound card registered"
# The card registers before the ADSP can open audio graphs. A PulseAudio restarted within a few
# seconds loads fine but then fails every stream with "graph open failed" (-131), so wait.
sleep 15
exit 0
