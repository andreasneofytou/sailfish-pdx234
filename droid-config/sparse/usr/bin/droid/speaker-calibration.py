#!/usr/bin/python3
# Copies the factory calibration of the loudspeakers from Sony's trim area (TA) to
# /run/droid-speaker-calibration, where the stand-in libmiscta.so in
# /usr/libexec/droid-hybris/system/lib64 serves it to the audio library inside PulseAudio.
# PulseAudio runs as the user and must not reach the daemon's socket: it accepts writes as well.
# Only the read commands are used here. Runs as root from adsp-audio-restart.sh.
import os
import socket
import struct
import sys
import time

SOCKET = "/dev/socket/tad"
OUT = "/run/droid-speaker-calibration"
UNITS = range(4700, 4715)
PARTITION = 1
READ, SIZE = 0, 1
MAX_UNIT = 64


def receive(sock, count):
    data = b""
    while len(data) < count:
        chunk = sock.recv(count - len(data))
        if not chunk:
            raise OSError("tad closed the connection")
        data += chunk
    return data


def request(command, *args):
    payload = b"".join(struct.pack(">I", arg) for arg in args)
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.settimeout(3)
        sock.connect(SOCKET)
        sock.sendall(struct.pack(">IBII", len(payload) + 9, 0, PARTITION, command) + payload)
        reply = receive(sock, struct.unpack(">I", receive(sock, 4))[0])
    return struct.unpack(">I", reply[:4])[0], reply[4:]


def read_unit(unit):
    status, reply = request(SIZE, unit)
    if status:
        return None
    size = struct.unpack(">I", reply[:4])[0]
    if not 0 < size <= MAX_UNIT:
        return None
    status, reply = request(READ, unit, size)
    return None if status else reply[4:]


def main():
    deadline = time.monotonic() + 10
    while True:
        try:
            values = {unit: read_unit(unit) for unit in UNITS}
            break
        except OSError as error:
            if time.monotonic() > deadline:
                sys.exit("Speaker calibration not available: %s" % error)
            time.sleep(0.5)
    os.makedirs(OUT, mode=0o755, exist_ok=True)
    found = 0
    for unit, value in values.items():
        if value is None:
            continue
        path = os.path.join(OUT, str(unit))
        with open(path + ".new", "wb") as out:
            out.write(value)
        os.chmod(path + ".new", 0o644)
        os.rename(path + ".new", path)
        found += 1
    print("Speaker calibration: %d of %d values found" % (found, len(UNITS)))


main()
