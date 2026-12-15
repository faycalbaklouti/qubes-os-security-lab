#!/usr/bin/python3
"""save.py DOMID: send qmemman the 'save' request qubesd sends when a qube reboots (qubes/qmemman/client.py)."""
import socket
import sys
import time

sock = socket.socket(socket.AF_UNIX)
sock.connect("/var/run/qubes/qmemman.sock")
t_sent = time.monotonic()
sock.send(("save %s\n" % sys.argv[1]).encode("ascii"))
resp = sock.recv(1024).strip()
sock.close()
print("%.3f save %s -> %s" % (t_sent, sys.argv[1], resp.decode()))
