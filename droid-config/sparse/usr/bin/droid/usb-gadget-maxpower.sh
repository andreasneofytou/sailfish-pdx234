#!/bin/sh
# The hybris-boot gadget (g1) is created with the configfs default MaxPower of 2 mA, and the
# charger then draws nothing from a computer's USB port. Raise it to 500 mA. MaxPower can only
# change while the gadget is unbound, so this drops the USB connection for a moment: run it
# before Android's services and the user session use the ADSP, which also serves USB.
G=/sys/kernel/config/usb_gadget/g1
C=$G/configs/c.1
[ -f "$C/MaxPower" ] || exit 0
[ "$(cat "$C/MaxPower")" -ge 500 ] && exit 0
udc=$(cat "$G/UDC")
echo "" > "$G/UDC" 2>/dev/null
echo 500 > "$C/MaxPower"
[ -n "$udc" ] && echo "$udc" > "$G/UDC"
echo "USB gadget MaxPower set to $(cat "$C/MaxPower") mA"
