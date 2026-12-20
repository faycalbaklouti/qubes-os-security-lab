#!/usr/bin/env python3
"""Report what changed in the Xen wave's finder lanes since the last run.

usage: wave_status.py [--remote HOST] [--lanes-root DIR] [--base DIR] [--state FILE]

Finder lanes are R/XF44-NNNN (chunk X44-NNNN), R/XF43-NNNN (X43-NNNN) and
R/XFC-NNNN (calibration chunk C-NNNN); a lane dir whose chunk id is not in
chunks.tsv is ignored and not counted. For every lane with a STATUS file it
runs ledger_check on LEDGER.tsv and reads the "## LEAD <id> | <path>:<line> |"
lines of FINDINGS.md. It prints only what changed since the previous run:

  XW-GATE-FAIL <lane> missing=<n> bad=<n> extra=<n>   gate failure (again when the counts change);
                                                       a missing LEDGER.tsv counts as bad=1
  XW-LEAD <lane> <lead id> <path>:<line>               each new lead (a lead id counts once per lane)
  XW-LEAD-MALFORMED <lane> line=<n>                    a "## LEAD" line that does not parse
  XW-NOSTATUS <lane>                                   lane dir created more than 3 hours ago, no STATUS
  XW-PROGRESS finished=<n>/<chunks> leads=<n> gatefail=<n>
                                     after every 25 newly finished lanes, and once when every chunk is finished

A lane's start is the lane dir's birth time where the filesystem records it,
else the dir's own mtime, and never later than the first run that saw it; the
files inside the dir play no part.

It never writes to a lane dir. With --remote it reads all lane dirs through a
single ssh call to HOST; without it, it reads them locally. The state file
(default ~/.cache/xenwave/wave-status.json) remembers what was reported.
"""
import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ledger_check  # noqa: E402

NOSTATUS_SECONDS = 3 * 3600
PROGRESS_STEP = 25
LANE_RE = re.compile(r"^XF(44|43|C)-(\d{4})$")
LEAD_RE = re.compile(r"^## LEAD (\S+) \| ([^|:\s]+):(\d+) \|")

COLLECTOR = r'''
import json, os, re, subprocess, sys

def collect(root):
    lanes = {}
    names = sorted(n for n in os.listdir(root) if re.match(r"^XF(44|43|C)-\d{4}$", n)
                   and os.path.isdir(os.path.join(root, n)))
    births = {}
    if names:
        r = subprocess.run(["stat", "-c", "%W %n"] + [os.path.join(root, n) for n in names],
                           capture_output=True, text=True)
        for line in r.stdout.splitlines():
            t, _, path = line.partition(" ")
            if t.isdigit() and int(t) > 0:
                births[os.path.basename(path)] = int(t)
    for name in names:
        try:
            lanes[name] = read_lane(os.path.join(root, name), births.get(name))
        except FileNotFoundError:
            continue
    return lanes

def read_lane(d, birth):
    started = os.lstat(d).st_mtime
    if birth is not None:
        started = min(started, birth)
    lane = {"started": started, "status": None, "ledger": None, "leads": []}
    status = os.path.join(d, "STATUS")
    if os.path.isfile(status):
        with open(status, errors="replace") as f:
            lane["status"] = (f.readline().strip() or "(empty)")
        ledger = os.path.join(d, "LEDGER.tsv")
        if os.path.isfile(ledger):
            with open(ledger, errors="replace") as f:
                lane["ledger"] = f.read()
        findings = os.path.join(d, "FINDINGS.md")
        if os.path.isfile(findings):
            with open(findings, errors="replace") as f:
                lane["leads"] = [[no, line.rstrip("\n")] for no, line in enumerate(f, 1)
                                 if line.startswith("## LEAD")]
    return lane

if __name__ == "__main__":
    json.dump(collect(sys.argv[1]), sys.stdout)
'''


def collect_local(root):
    ns = {"__name__": "collector"}
    exec(COLLECTOR, ns)
    return ns["collect"](root)


def collect_remote(host, root):
    ssh = os.environ.get("XW_SSH", "ssh").split()
    r = subprocess.run(ssh + ["-o", "BatchMode=yes", host, "python3", "-", root], input=COLLECTOR,
                       capture_output=True, text=True, timeout=600)
    if r.returncode != 0:
        raise SystemExit(f"remote collection on {host} failed: {r.stderr.strip()[-500:]}")
    return json.loads(r.stdout)


def chunk_of(lane):
    m = LANE_RE.match(lane)
    return ("C" if m.group(1) == "C" else "X" + m.group(1)) + "-" + m.group(2)


def chunk_ids(base):
    with open(os.path.join(base, "chunks.tsv")) as f:
        return {line.split("\t", 1)[0] for line in f if re.match(r"^(X44|X43|C)-\d{4}\t", line)}


def gate(lane, ledger_text, base):
    """[missing, bad, extra] of the lane's ledger; without LEDGER.tsv every function is missing and bad is 1."""
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "LEDGER.tsv")
        with open(path, "w") as f:
            f.write(ledger_text or "")
        result = ledger_check.check(chunk_of(lane), path, base)
    return [len(result.missing), len(result.bad) + (1 if ledger_text is None else 0), len(result.extra)]


def load_state(path):
    try:
        with open(path) as f:
            return json.load(f)
    except FileNotFoundError:
        return {"lanes": {}, "progress_at": 0, "final_done": False}


def save_state(path, state):
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(state, f, indent=1, sort_keys=True)
    os.replace(tmp, path)


def update(lanes, state, base, now):
    out = []
    chunks = chunk_ids(base)
    total = len(chunks)
    finished = gatefail = leads = 0
    for name, lane in sorted(lanes.items()):
        if chunk_of(name) not in chunks:
            continue
        st = state["lanes"].setdefault(name, {"gate": None, "leads": [], "malformed": [], "nostatus": False,
                                              "first_seen": now})
        if lane["status"] is None:
            started = min(lane["started"], st["first_seen"])
            if now - started > NOSTATUS_SECONDS and not st["nostatus"]:
                out.append(f"XW-NOSTATUS {name}")
                st["nostatus"] = True
            continue
        finished += 1
        g = gate(name, lane["ledger"], base)
        if any(g):
            gatefail += 1
            if g != st["gate"]:
                out.append(f"XW-GATE-FAIL {name} missing={g[0]} bad={g[1]} extra={g[2]}")
        st["gate"] = g
        lane_leads = set()
        for no, line in lane["leads"]:
            m = LEAD_RE.match(line)
            if not m:
                if line not in st["malformed"]:
                    out.append(f"XW-LEAD-MALFORMED {name} line={no}")
                    st["malformed"].append(line)
                continue
            lead_id = m.group(1)
            if lead_id in lane_leads:
                continue
            lane_leads.add(lead_id)
            if lead_id not in st["leads"]:
                out.append(f"XW-LEAD {name} {lead_id} {m.group(2)}:{m.group(3)}")
                st["leads"].append(lead_id)
        leads += len(lane_leads)
    progress = f"XW-PROGRESS finished={finished}/{total} leads={leads} gatefail={gatefail}"
    if finished - state["progress_at"] >= PROGRESS_STEP:
        out.append(progress)
        state["progress_at"] = finished
    elif total and finished >= total and not state["final_done"]:
        out.append(progress)
    if total and finished >= total:
        state["final_done"] = True
    return out


def main(argv=None):
    here = os.path.dirname(os.path.abspath(__file__))
    ap = argparse.ArgumentParser(description="Print what changed in the Xen wave's finder lanes.")
    ap.add_argument("--remote", help="read the lane dirs on this host through one ssh call")
    ap.add_argument("--lanes-root", default="/srv/qubes-lab/runs/completion-20261212")
    ap.add_argument("--base", default=here, help="wave dir with chunks.tsv and chunks/")
    ap.add_argument("--state", default=os.path.expanduser("~/.cache/xenwave/wave-status.json"))
    ap.add_argument("--now", type=float, default=None, help=argparse.SUPPRESS)
    args = ap.parse_args(argv)
    lanes = collect_remote(args.remote, args.lanes_root) if args.remote else collect_local(args.lanes_root)
    state = load_state(args.state)
    out = update(lanes, state, args.base, args.now if args.now is not None else time.time())
    save_state(args.state, state)
    for line in out:
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
