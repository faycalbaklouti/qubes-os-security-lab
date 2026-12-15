#!/usr/bin/python3
"""For each start-up run (A1-A3): the firewall qube's state when dom0 got the
qube's start request, and that request's time minus the time `qubes-network`
finished in the firewall qube (negative: the qube was started while the
firewall qube booted).

usage: start-timing.py RUNS_DIR > start-timing.txt
"""
import os
import re
import sys

runs_dir = sys.argv[1]
CLIENT_START = re.compile(r"qvm-start client \(firewall qube state (\w+)\)")
FW_RETURNED = re.compile(r"qvm-start \S+ returned")
NETWORK_DONE = re.compile(r"T(\d\d:\d\d:\d\d\.\d+)\+00:00 .*Finished qubes-network\.service")


def seconds(clock):
    h, m, s = clock.split(":")
    return int(h) * 3600 + int(m) * 60 + float(s)


rows = []
for run in sorted(os.listdir(runs_dir)):
    if not re.match(r"A[123]-", run):
        continue
    request = state = fw_returned = None
    for line in open(os.path.join(runs_dir, run, "events.log")).read().splitlines():
        fields = line.split(" ", 3)
        if len(fields) < 4:
            continue
        m = CLIENT_START.search(fields[3])
        if m and request is None:
            request, state = seconds(fields[1]), m.group(1)
        elif FW_RETURNED.search(fields[3]) and "client" not in fields[3] and fw_returned is None:
            fw_returned = seconds(fields[1])
    network_done = None
    for line in open(os.path.join(runs_dir, run, "fw-end.txt")).read().splitlines():
        m = NETWORK_DONE.search(line)
        if m:
            network_done = seconds(m.group(1))
    rows.append((run, state, request - network_done, request - fw_returned))

print("run | firewall qube state at the start request | request minus qubes-network finished (s) | request minus firewall qube's qvm-start return (s)")
for run, state, to_network, to_return in rows:
    print("%s | %s | %.2f | %.2f" % (run, state, to_network, to_return))
print("started while the firewall qube booted: %d; after it had finished starting: %d"
      % (sum(1 for r in rows if r[2] < 0), sum(1 for r in rows if r[2] >= 0)))
