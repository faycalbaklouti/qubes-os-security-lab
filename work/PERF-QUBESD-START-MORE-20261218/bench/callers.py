#!/usr/bin/python3
"""Print callers and callees of the functions that matter for qubesd startup.

usage: callers.py <profile.prof>
"""
import sys
import pstats

s = pstats.Stats(sys.argv[1])
s.sort_stats("cumulative")
for pattern in (
    r"metadata/__init__.py:\d+\(entry_points\)",
    r"utils.py:\d+\(get_entry_point_one\)",
    r"app.py:\d+\(__getitem__\)",
    r"app.py:\d+\(vms\)",
    r"app.py:\d+\(__contains__\)",
):
    s.print_callers(pattern)
for pattern in (
    r"qubesd.py:\d+\(main\)",
    r"app.py:\d+\(load\)",
    r"app.py:\d+\(__init__\)",
    r"app.py:\d+\(stop_storage\)",
):
    s.print_callees(pattern)
