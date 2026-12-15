#!/usr/bin/env python3
"""Print dom0's clocks with a label. usage: clocks.py LABEL..."""
import sys
import time

print("%s: realtime=%.3f monotonic=%.3f boottime=%.3f boottime-monotonic=%.3f" % (
    " ".join(sys.argv[1:]), time.time(), time.monotonic(),
    time.clock_gettime(time.CLOCK_BOOTTIME),
    time.clock_gettime(time.CLOCK_BOOTTIME) - time.monotonic()))
