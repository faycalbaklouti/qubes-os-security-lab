#!/usr/bin/python3 -u
import errno, socket, sys, time

bid = open("/proc/sys/kernel/random/boot_id").read().strip()[:8]
seq = 0
while True:
    seq += 1
    for kind, ip, port in [
        ("ok", "203.0.113.10", 9999),
        ("f77", "198.51.100.77", 53531),
        ("f78", "198.51.100.78", 53531),
    ]:
        try:
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            s.sendto(("V11352 %s %s %d" % (bid, kind, seq)).encode(), (ip, port))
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
    if seq % 250 == 1:
        print("%.3f seq=%d" % (time.time(), seq), flush=True)
    time.sleep(0.02)
