#!/usr/bin/env python3
"""EXP-U27-ver: from a diag-spin dom0.log, print how long dom0 stayed awake after the suspend request,
how long it slept, and each qube vCPU's CPU time used between the snapshots around those steps.
usage: diag-summary.py DOM0_LOG"""
import re
import sys

snaps, req = [], None
for line in open(sys.argv[1], errors="replace"):
    m = re.match(r"^--- (\d+\.\d+) \S+ (.*?)(?: \| (.*?) \| dom0 load (\S+)(?: \| user.slice (.*))?)?$", line.rstrip("\n"))
    if not m:
        continue
    t, label, cpu = float(m.group(1)), m.group(2), m.group(3)
    if label.startswith("systemctl suspend requested"):
        req = t
        continue
    if cpu:
        snaps.append((t, label, {k: float(v) for k, v in (x.split("=") for x in cpu.split())}, m.group(5) or ""))
if req is None or len(snaps) < 4:
    sys.exit("log incomplete")
gap_i = max(range(1, len(snaps)), key=lambda i: snaps[i][0] - snaps[i - 1][0])
before, after = snaps[gap_i - 1], snaps[gap_i]
print("awake after the suspend request: %.0f s; then no snapshot for %.0f s (asleep)" % (before[0] - req, after[0] - before[0]))
frozen = [x for x in snaps if "frozen 1" in x[3]]
if frozen:
    print("user.slice reported frozen from %.0f s after the request (snapshot \"%s\") to %.0f s after it" % (frozen[0][0] - req, frozen[0][1], frozen[-1][0] - req))
else:
    print("user.slice was never reported frozen in a snapshot")


def used(a, b, title):
    dt = b[0] - a[0]
    parts = []
    for k in sorted(a[2]):
        if k in b[2] and not k.startswith("Domain-0"):
            parts.append("%s %.1f" % (k.replace("e2e-u27v-", ""), b[2][k] - a[2][k]))
    d0 = sum(b[2][k] - a[2][k] for k in a[2] if k.startswith("Domain-0") and k in b[2])
    print("%s (%.0f s of wall time): qube vCPUs used %s s; dom0, all vCPUs: %.1f s" % (title, dt, ", ".join(parts), d0))


idle = [x for x in snaps if x[1].startswith("idle")]
alarm = [x for x in snaps if x[1].startswith("RTC alarm")]
if len(idle) >= 2:
    used(idle[0], idle[-1], "idle, before anything")
if len(alarm) >= 2:
    used(alarm[0], alarm[-1], "after the RTC alarm was set")
used(alarm[-1] if alarm else snaps[0], before, "from the suspend request until dom0 stopped")
later = [x for x in snaps[gap_i:] if not x[1].startswith("end")]
if len(later) >= 2:
    used(later[0], later[-1], "after the wake-up")
