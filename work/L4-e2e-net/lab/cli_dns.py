#!/usr/bin/python3
# one persistent UDP/53 socket in the client qube: query 10.139.1.1 every 0.5 s
import socket, struct, sys, time
dur = float(sys.argv[1])
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.bind(("0.0.0.0", 40053))
s.settimeout(0.4)
q = struct.pack(">HHHHHH", 0x1234, 0x0100, 1, 0, 0, 0) + b"\x07example\x03com\x00\x00\x01\x00\x01"
end = time.time() + dur
sent = ok = 0
while time.time() < end:
    s.sendto(q, ("10.139.1.1", 53)); sent += 1
    try:
        s.recvfrom(4096); ok += 1
    except socket.timeout:
        pass
    time.sleep(0.5)
print(f"client: sent={sent} replies={ok} src_port=40053")
