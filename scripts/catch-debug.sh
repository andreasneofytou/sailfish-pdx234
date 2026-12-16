#!/bin/bash
# Bring-up helper: catch the init-debug telnet window (port 2323, about a minute after
# switch_root, before usb-moded takes the USB gadget over) and make the next boots debuggable:
#   - mask usb-moded, so hybris-boot's RNDIS network and telnetd stay up
#   - make the systemd journal persistent, so a whole boot can be read afterwards
# Undo later with:  rm /etc/systemd/system/usb-moded.service
#
# In this phase nothing on the phone serves DHCP, so the PC may have no IPv4 address on the
# link. The phone is then reached over IPv6 link-local: a multicast ping finds its address.
# Run it, then (re)boot the phone into Sailfish.
set -u
IF=${IF:-enp14s0f3u2}
CMDS='ln -sf /dev/null /etc/systemd/system/usb-moded.service
mkdir -p /var/log/journal
systemctl daemon-reload 2>/dev/null; systemctl stop usb-moded 2>/dev/null; journalctl --flush 2>/dev/null
sync
echo CATCH-DONE $(cat /proc/uptime)
'
try() {  # $1 = address for nc
    local out
    out=$( (printf '%s' "$CMDS"; sleep 3) | timeout 6 nc "$1" 2323 2>&1 | tr -d '\r')
    if printf '%s' "$out" | grep -q 'CATCH-DONE [0-9]'; then
        printf '%s\n' "$out" | grep 'CATCH-DONE [0-9]'
        echo "usb-moded masked and persistent journal enabled (via $1)"
        exit 0
    fi
}
echo "waiting for the phone on $IF ..."
for i in $(seq 1 1200); do
    if [ -e /sys/class/net/$IF ]; then
        try 192.168.2.15
        own=$(ip -6 addr show dev $IF scope link 2>/dev/null | sed -n 's/.*inet6 \(fe80[^/]*\).*/\1/p' | head -1)
        for a in $(ping -6 -c2 -W1 -I $IF ff02::1 2>/dev/null | sed -n 's/.*from \(fe80[^%: ]*\).*/\1/p' | sort -u); do
            [ "$a" = "$own" ] && continue
            echo "phone link-local: $a"
            try "$a%$IF"
        done
    fi
    sleep 1
done
echo "timed out" >&2
exit 1
