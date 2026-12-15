#!/usr/bin/python3
"""Per-run table for the proof page, from the run folders that count.py wrote.

usage: summarize.py RUNS_DIR > runs.md
One row per run: case, the description from its first event, the arrivals at
the upstream qube (allowed, and forbidden UDP .77 / UDP .78 / TCP SYN) over the
whole run, and the phase rows that carry forbidden packets, if any.
"""
import os
import re
import sys

runs_dir = sys.argv[1]
CASES = [
    ("A1", "start-up: qube started while its firewall qube boots"),
    ("A2", "start-up: qube started while its firewall qube boots, firewall start stretched to 15 s by a qubes-firewall.d hook"),
    ("A3", "start-up: qube started while its named disposable firewall qube boots"),
    ("A4b", "start-up: qube started while its firewall qube shuts down (short delays)"),
    ("A4", "start-up: qube started after a shutdown request to its firewall qube"),
    ("A5", "start-up: injected qubes-firewall start failure"),
    ("B1", "shutdown: plain qvm-shutdown with the qube running"),
    ("B2", "shutdown: qvm-shutdown --force with the qube running, then start again"),
    ("B3", "shutdown: poweroff inside the firewall qube, then start again"),
    ("B4", "shutdown: qvm-kill, then start again"),
    ("B5", "shutdown: qube and firewall qube forced together (the --all path), then start again"),
    ("C1", "run time: systemctl restart qubes-firewall x5"),
    ("C2", "run time: SIGKILL to qubes-firewall x3"),
    ("C3", "run time: Python exception in qubes-firewall (malformed local rule)"),
    ("C4", "run time: systemctl reload qubes-firewall x10"),
    ("D1", "netvm change to a firewall qube that never served the qube"),
    ("D2", "netvm change back to a firewall qube holding the qube's old open rules"),
    ("E1", "qube stress traffic while its rules change"),
]
SUM = re.compile(r"allowed=(\d+) forbidden=(\d+)/(\d+)/(\d+)")
STARTED_AFTER_BOOT = {
    "A1": "start-up: qube started after its firewall qube had finished starting",
    "A2": "start-up: qube started after its firewall qube had finished starting (firewall start stretched to 15 s)",
    "A3": "start-up: qube started after its named disposable firewall qube had finished starting",
}
CLIENT_START = re.compile(r"qvm-start client \(firewall qube state (\w+)\)")


def case_of(run):
    for prefix, label in CASES:
        if run.startswith(prefix + "-"):
            return prefix, label
    return "?", "?"


rows = []
for run in sorted(os.listdir(runs_dir)):
    p = os.path.join(runs_dir, run, "phases.txt")
    if not os.path.isfile(p):
        continue
    lines = open(p).read().splitlines()
    m = SUM.search(lines[-1])
    if not m:
        continue
    leaks = [l.split("  ", 3)[-1].strip() for l in lines[1:-1]
             if re.search(r"forbidden=(?!0/0/0)", l)]
    prefix, label = case_of(run)
    if prefix in STARTED_AFTER_BOOT:
        events = open(os.path.join(runs_dir, run, "events.log")).read()
        if CLIENT_START.search(events).group(1) == "Running":
            label = STARTED_AFTER_BOOT[prefix]
    rows.append((prefix, run, label, m.groups(), "; ".join(leaks)))

order = {p: i for i, (p, _l) in enumerate(CASES)}
rows.sort(key=lambda r: (order.get(r[0], 99), r[1]))
print("| Run | Case | Allowed | Forbidden: UDP .77 / UDP .78 / TCP SYN | Phases with forbidden packets |")
print("|---|---|---|---|---|")
for prefix, run, label, (ok, a, b, c), leaks in rows:
    print("| `%s` | %s | %s | %s / %s / %s | %s |" % (run, label, ok, a, b, c, leaks or "none"))
