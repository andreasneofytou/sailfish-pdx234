#!/usr/bin/env python3
"""Run a shell command on the phone over the USB telnet debug shell.

Usage: phone-run.py '<command>' [timeout in seconds]
"""
import re
import socket
import sys
import time

cmd = sys.argv[1]
timeout = float(sys.argv[2]) if len(sys.argv) > 2 else 30
s = socket.create_connection(("192.168.2.15", 2323), timeout=timeout)
time.sleep(0.5)
s.recv(65536)
s.sendall((cmd + "; echo __EN''D__$?\n").encode())
buf = b""
start = time.time()
while time.time() - start < timeout:
    try:
        data = s.recv(65536)
    except socket.timeout:
        break
    if not data:
        break
    buf += data
    if re.search(rb"__END__\d+", buf):
        break
out = buf.decode(errors="replace").replace("\r", "")
if out.startswith(cmd[:20]):
    out = out.split("\n", 1)[1]
print(out)
