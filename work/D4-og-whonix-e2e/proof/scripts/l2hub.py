#!/usr/bin/python3
# Tiny UDP L2 hub for the Whonix internal network of lane D4: every QEMU "-netdev socket,udp=" peer
# sends frames here; each frame is copied to every other known peer. Bound to 127.0.0.1 only.
import socket
import sys

hub = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
hub.bind(("127.0.0.1", int(sys.argv[1])))
peers = [("127.0.0.1", int(p)) for p in sys.argv[2:]]
while True:
    frame, src = hub.recvfrom(65536)
    for p in peers:
        if p != src:
            hub.sendto(frame, p)
