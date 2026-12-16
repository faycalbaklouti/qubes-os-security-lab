#!/usr/bin/env python3
"""Count probe packets (IPv4 dst 192.0.2.0/24) that ARRIVE on a network interface, without touching netfilter.
usage: vifcount.py IFACE STOPFILE OUT.json"""
import json, os, socket, sys, time
iface, stopfile, out = sys.argv[1], sys.argv[2], sys.argv[3]
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.ntohs(0x0800))
s.bind((iface, 0)); s.settimeout(0.3)
res = {"iface": iface, "arrived_udp": 0, "arrived_tcp": 0, "first": None, "last": None, "src": {}}
deadline = time.time() + 900
while time.time() < deadline and not os.path.exists(stopfile):
    try:
        pkt, addr = s.recvfrom(256)
    except socket.timeout:
        continue
    if addr[2] == 4:      # PACKET_OUTGOING
        continue
    ip = pkt[14:]
    if len(ip) < 20 or ip[16:19] != bytes([192, 0, 2]):
        continue
    now = time.time()
    if ip[9] == 17: res["arrived_udp"] += 1
    elif ip[9] == 6: res["arrived_tcp"] += 1
    src = socket.inet_ntoa(ip[12:16]); res["src"][src] = res["src"].get(src, 0) + 1
    if res["first"] is None: res["first"] = now
    res["last"] = now
json.dump(res, open(out, "w"))
