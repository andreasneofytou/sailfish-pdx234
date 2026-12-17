#!/bin/sh
# connman brings wlan0 up once, the moment the interface appears. On this phone that is while the
# Wi-Fi driver powers the chip down after its start-up check, so the attempt fails, connman never
# retries, and Wi-Fi shows as on but never connects until it is switched off and on again. Wait
# until wlan0 can be brought up, then do that switch for the user if Wi-Fi is enabled.
i=0
while [ ! -e /sys/class/net/wlan0 ] && [ $i -lt 120 ]; do sleep 1; i=$((i + 1)); done
[ -e /sys/class/net/wlan0 ] || { echo "No wlan0"; exit 0; }
i=0
until ip link set wlan0 up 2>/dev/null; do
    [ $i -ge 30 ] && { echo "wlan0 cannot be brought up"; exit 0; }
    sleep 1; i=$((i + 1))
done
sleep 3
ifaces=$(dbus-send --system --print-reply --dest=fi.w1.wpa_supplicant1 /fi/w1/wpa_supplicant1 \
    org.freedesktop.DBus.Properties.Get string:fi.w1.wpa_supplicant1 string:Interfaces 2>/dev/null \
    | grep -c "object path")
if [ "$ifaces" -gt 0 ]; then
    echo "connman already manages wlan0"
    exit 0
fi
if connmanctl technologies | grep -A3 "/technology/wifi" | grep -q "Powered = True"; then
    echo "connman did not take wlan0, switching Wi-Fi off and on"
    connmanctl disable wifi
    sleep 1
    connmanctl enable wifi
fi
exit 0
