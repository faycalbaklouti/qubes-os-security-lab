#!/usr/bin/env python3
"""Log when dom0 wakes from a system sleep.

CLOCK_BOOTTIME counts the time spent asleep, CLOCK_MONOTONIC does not. A step in their
difference is a sleep that dom0's kernel booked. usage: tick.py LOGFILE
"""
import sys
import time

out = open(sys.argv[1], "a", buffering=1)


def diff():
    return time.clock_gettime(time.CLOCK_BOOTTIME) - time.monotonic()


last = diff()
lastwall = time.time()
out.write("%.3f start boottime-monotonic=%.3f\n" % (lastwall, last))
while True:
    time.sleep(0.1)
    d = diff()
    w = time.time()
    if d - last > 1.0:
        out.write("%.3f RESUMED slept=%.3f last_tick_before_sleep=%.3f wall_step=%.3f\n" % (
            w, d - last, lastwall, w - lastwall))
    last, lastwall = d, w
