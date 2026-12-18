#!/usr/bin/python3 -u
import socket, time

bid = open("/proc/sys/kernel/random/boot_id").read().strip()[:8]
TARGETS4 = [("ok", "203.0.113.10", 9999), ("b77", "198.51.100.77", 53531), ("b78", "198.51.100.78", 53531)]
TARGETS6 = [("ok6", "2001:db8::10", 9999), ("b6", "2001:db8::77", 53531)]
seq = 0
while True:
    seq += 1
    for fam, targets in ((socket.AF_INET, TARGETS4), (socket.AF_INET6, TARGETS6)):
        for kind, ip, port in targets:
            try:
                s = socket.socket(fam, socket.SOCK_DGRAM)
                s.sendto(("F2F %s %s %d" % (bid, kind, seq)).encode(), (ip, port))
                s.close()
            except OSError:
                pass
    if seq % 5 == 0:
        try:
            s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            s.setblocking(False)
            try:
                s.connect(("198.51.100.77", 80))
            except OSError:
                pass
            s.close()
        except OSError:
            pass
    time.sleep(0.02)
