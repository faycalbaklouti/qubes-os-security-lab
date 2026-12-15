#!/usr/bin/python3 -u
"""EXP-11352-ORDER probe, runs as root in the client qube from early boot.

Based on the EXP-U27-ver probe. Every INTERVAL seconds it sends one marked UDP
packet to each target from a new socket (new source port), so each packet is a
new flow that the firewall qube judges by its rules, not by "established"
state. Every fifth round it also starts one TCP connection to a forbidden host
(a single SYN). The client's rules allow only the "ok" target.

Log (/run/e2e-probe.log): a "start" line, the first successful send, every
change between "sending works" and "sending fails" (with the errno), and one
summary line per second.
"""
import os
import socket
import time

INTERVAL = 0.02
TARGETS = (
    ("ok", "203.0.113.10", 9999),     # allowed by the client's rules
    ("f77", "198.51.100.77", 53531),  # forbidden
    ("f78", "198.51.100.78", 53531),  # forbidden
)
LOG = "/run/e2e-probe.log"

boot = open("/proc/sys/kernel/random/boot_id").read().strip()[:8]
log = open(LOG, "a", buffering=1)


def clocks():
    return "wall=%.3f boot=%.3f" % (
        time.time(), time.clock_gettime(time.CLOCK_BOOTTIME))


log.write("start boot=%s pid=%d %s\n" % (boot, os.getpid(), clocks()))
seq = 0
state = None
sent = errs = 0
last_summary = time.monotonic()
while True:
    seq += 1
    ok_round = True
    err_text = ""
    for kind, ip, port in TARGETS:
        try:
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            s.sendto(("O352 %s %s %d" % (boot, kind, seq)).encode(), (ip, port))
            s.close()
            sent += 1
        except OSError as e:
            ok_round = False
            errs += 1
            err_text = "%s errno=%s" % (kind, e.errno)
    if seq % 5 == 0:
        try:
            t = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            t.setblocking(False)
            try:
                t.connect(("198.51.100.77", 80))
            except OSError:
                pass
            t.close()
        except OSError:
            pass
    if ok_round != state:
        if ok_round:
            log.write("sending-works seq=%d %s\n" % (seq, clocks()))
        else:
            log.write("sending-fails seq=%d %s %s\n" % (seq, err_text, clocks()))
        state = ok_round
    now = time.monotonic()
    if now - last_summary >= 1:
        log.write("sum seq=%d sent=%d errs=%d %s\n" % (seq, sent, errs, clocks()))
        last_summary = now
    time.sleep(INTERVAL)
