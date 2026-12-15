#!/usr/bin/env python3
"""Whonix/whonix-firewall#22 workstation probes (defensive test traffic), run as user. IPv6 UDP and ICMPv6 echo must be
rejected by the workstation firewall; an IPv6 TCP SYN to the gateway's link-local address must still leave.
usage: ws-probe6.py MARKER GATEWAY_IPV4 GATEWAY_LINKLOCAL"""
import socket, subprocess, sys
marker, gw4, gw6 = sys.argv[1:4]
idx = socket.if_nametoindex("eth0")
def udp6(dst, label):
    s = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
    try:
        for i in range(3):
            s.sendto(("%s %s %d" % (marker, label, i)).encode(), (dst, 9999, 0, idx))
        print("IPv6 UDP to %s%%eth0 port 9999 (%s): sent 3 datagrams (no local error)" % (dst, label))
    except OSError as e:
        print("IPv6 UDP to %s%%eth0 port 9999 (%s): send rejected locally: %s" % (dst, label, e))
udp6("ff02::1", "all-nodes multicast")
udp6(gw6, "gateway link-local")
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
try:
    s.sendto(("%s ipv4-control" % marker).encode(), (gw4, 9999))
    print("IPv4 UDP to %s port 9999 (control): sent (no local error)" % gw4)
except OSError as e:
    print("IPv4 UDP to %s port 9999 (control): send rejected locally: %s" % (gw4, e))
t = socket.socket(socket.AF_INET6, socket.SOCK_STREAM)
t.settimeout(5)
try:
    t.connect((gw6, 9050, 0, idx))
    print("IPv6 TCP to [%s%%eth0]:9050: connected" % gw6)
except OSError as e:
    print("IPv6 TCP to [%s%%eth0]:9050: %s: %s" % (gw6, e.__class__.__name__, e))
r = subprocess.run(["ping", "-6", "-c", "2", "-W", "1", "ff02::1%eth0"], capture_output=True, text=True)
out = (r.stdout + r.stderr).strip().splitlines()
print("ping -6 -c 2 ff02::1%%eth0: rc %d; %s" % (r.returncode, " | ".join(out[-2:])))
