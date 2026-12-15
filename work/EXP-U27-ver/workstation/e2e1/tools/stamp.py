#!/usr/bin/env python3
"""Prefix every input line with dom0's wall clock (one time base for all logs of a run)."""
import sys
import time

for line in sys.stdin:
    sys.stdout.write("%.3f %s" % (time.time(), line))
    sys.stdout.flush()
