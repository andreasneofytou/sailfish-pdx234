#!/bin/bash
# Bring-up helper: catch the init-debug telnet window (port 2323, about a minute after
# switch_root, before usb-moded takes the USB gadget over) and make the next boots debuggable:
#   - mask usb-moded, so hybris-boot's RNDIS network (192.168.2.15) and telnetd stay up
#   - make the systemd journal persistent, so a whole boot can be read afterwards
# Undo later with:  rm /etc/systemd/system/usb-moded.service
# Run it, then (re)boot the phone into Sailfish.
set -u
IP=192.168.2.15
CMDS='ln -sf /dev/null /etc/systemd/system/usb-moded.service
mkdir -p /var/log/journal
systemctl daemon-reload 2>/dev/null; systemctl stop usb-moded 2>/dev/null; journalctl --flush 2>/dev/null
sync
echo CATCH-DONE $(cat /proc/uptime)
'
echo "waiting for $IP:2323 ..."
for i in $(seq 1 600); do
    if timeout 1 bash -c "exec 3<>/dev/tcp/$IP/2323" 2>/dev/null; then
        out=$( (printf '%s' "$CMDS"; sleep 3) | timeout 6 nc $IP 2323 2>&1 | tr -d '\r')
        if printf '%s' "$out" | grep -q 'CATCH-DONE [0-9]'; then
            printf '%s\n' "$out" | grep 'CATCH-DONE [0-9]'
            echo "usb-moded masked and persistent journal enabled"
            exit 0
        fi
    fi
    sleep 1
done
echo "timed out" >&2
exit 1
