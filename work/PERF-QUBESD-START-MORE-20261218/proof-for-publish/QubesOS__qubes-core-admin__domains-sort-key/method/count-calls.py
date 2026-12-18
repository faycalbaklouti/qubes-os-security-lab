#!/usr/bin/python3
"""Call counts and cumulative time of the functions the three changes touch.

usage: count-calls.py <file.prof>
"""
import pstats
import sys

WANT = {
    "entry_points", "get_entry_points", "get_entry_point_one", "vms",
    "__lt__", "sort_key", "get_vms_connected_to", "connected_vms",
    "is_connected_to",
}
stats = pstats.Stats(sys.argv[1])
rows = []
for (path, line, func), (_cc, ncalls, _tt, cumtime, _callers) in stats.stats.items():
    if func in WANT and ("qubes/" in path or "metadata/__init__" in path):
        rows.append((path.split("site-packages/")[-1], line, func, ncalls, cumtime))
for row in sorted(rows):
    print("%s:%d(%s) calls=%d cumtime=%.3f" % row)
