#!/usr/bin/env python3
"""RESUBMIT-V3-core-admin probe (runs in the client qube).

Every INTERVAL seconds it sends one marked UDP packet to each target. Each packet leaves from a
new socket (new source port), so each one is a new flow that the firewall qube judges by its
rules and not by "established" state. Every fifth round it also starts one TCP connection to
the forbidden host (a single SYN).

usage: probe.py NAME INTERVAL LOGFILE
"""
import os
import socket
import sys
import time

TARGETS = (
    ("ok", "203.0.113.10", 9999),     # allowed by the permanent rule
    ("f77", "198.51.100.77", 53531),  # forbidden by the permanent rules
    ("f78", "198.51.100.78", 53531),  # forbidden by the permanent rules
)
name, interval, logpath = sys.argv[1], float(sys.argv[2]), sys.argv[3]
log = open(logpath, "a", buffering=1)


def clocks():
    return "wall=%.3f mono=%.3f boot=%.3f" % (
        time.time(), time.monotonic(), time.clock_gettime(time.CLOCK_BOOTTIME))


log.write("start %s pid=%d %s\n" % (name, os.getpid(), clocks()))
seq = 0
last = time.monotonic()
lastwall = time.time()
while True:
    seq += 1
    for kind, ip, port in TARGETS:
        try:
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            s.sendto(("U27V %s %s %d" % (name, kind, seq)).encode(), (ip, port))
            s.close()
        except OSError as e:
            log.write("err seq=%d %s %r\n" % (seq, kind, e))
    if seq % 5 == 0:
        try:
            t = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            t.setblocking(False)
            try:
                t.connect(("198.51.100.77", 80))
            except OSError:
                pass
            t.close()
        except OSError as e:
            log.write("err seq=%d tcp %r\n" % (seq, e))
    now = time.monotonic()
    nowwall = time.time()
    if now - last > 3 or abs((nowwall - lastwall) - (now - last)) > 3:
        log.write("gap seq=%d mono_step=%.1f wall_step=%.1f %s\n" % (
            seq, now - last, nowwall - lastwall, clocks()))
    last, lastwall = now, nowwall
    if seq % 20 == 0:
        log.write("seq=%d %s\n" % (seq, clocks()))
    time.sleep(interval)
