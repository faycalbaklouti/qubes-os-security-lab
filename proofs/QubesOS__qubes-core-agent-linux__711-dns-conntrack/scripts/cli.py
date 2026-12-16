#!/usr/bin/python3
import socket
import struct
import sys
import time

mode, target, port, sport, dur = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), float(sys.argv[5])
end = time.time() + dur
sent = ok = 0
if mode == "udp":
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("0.0.0.0", sport))
    s.settimeout(0.4)
    query = struct.pack(">HHHHHH", 0x1234, 0x0100, 1, 0, 0, 0) + b"\x07example\x03com\x00\x00\x01\x00\x01"
    while time.time() < end:
        s.sendto(query, (target, port))
        sent += 1
        try:
            s.recvfrom(4096)
            ok += 1
        except socket.timeout:
            pass
        time.sleep(0.5)
    print(f"udp client {target}:{port} sport={sport}: sent={sent} replies={ok}")
else:
    s = socket.socket()
    s.bind(("0.0.0.0", sport))
    s.settimeout(5)
    s.connect((target, port))
    err = "none"
    while time.time() < end:
        try:
            s.send(("msg%03d" % sent).encode())
            sent += 1
            if port != 53:
                s.recv(100)
                ok += 1
        except OSError as e:
            err = str(e)
            break
        time.sleep(0.5)
    print(f"tcp client {target}:{port} sport={sport}: sent={sent} echoed={ok} error={err}")
