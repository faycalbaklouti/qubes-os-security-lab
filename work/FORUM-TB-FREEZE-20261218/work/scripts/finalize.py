#!/usr/bin/python3
"""Compute the final counts from proof-build/logs and fill the placeholders in
the proof README, SUMMARY.md and the forum fact sheet."""
import glob
import json
import os
import subprocess
import sys

L = "/srv/lanes/FORUM-TB-FREEZE-20261218"
LOGS = os.path.join(L, "proof-build", "logs")
TOR_DVMS = {"e2e-tbf-dvm-net", "e2e-tbf-dbg-dvm", "e2e-tbf-dbg-dvm2", "e2e-tbf-dvm-ff",
            "e2e-tbf-dvm-nolb", "e2e-tbf-dvm-hw"}


def span(values, unit=""):
    lo, hi = min(values), max(values)
    return ("%g%s" % (lo, unit)) if lo == hi else ("%g to %g%s" % (lo, hi, unit))


recs = []
for path in glob.glob(os.path.join(LOGS, "*.jsonl")):
    label = os.path.basename(path)[:-6]
    if label.startswith("sanity"):
        continue
    for line in open(path):
        if line.strip():
            r = json.loads(line)
            r["_label"] = label
            recs.append(r)

valid = [r for r in recs if r.get("verdict") in ("ok", "frozen")]
pre = [r for r in valid if r.get("mode") == "preload"]
norm = [r for r in valid if r.get("mode") != "preload"]
frozen = [r for r in valid if r["verdict"] == "frozen"]
ok = [r for r in valid if r["verdict"] == "ok"]
pre_tor = [r for r in pre if r.get("dvm") in TOR_DVMS]

late, late_nocap = [], []
for r in pre_tor:
    clock = (r.get("detect") or {}).get("clock") or {}
    start = clock.get("tb_start_uptime_s")
    steps = [(-s["delta_s"], round(s["t"] - start, 1)) for s in clock.get("sdwdate") or []
             if start is not None and s.get("t") is not None and s["t"] > start and s["delta_s"] < 0]
    if steps:
        late.append(steps)
        if not r["_label"].startswith("E3"):
            late_nocap.append(steps)
back = [round(d) for s in late for d, _ in s]
after = [a for s in late for _, a in s]
after_nocap = [a for s in late_nocap for _, a in s]
kills = sum(1 for r in pre if ((r.get("detect") or {}).get("clock") or {}).get("unpause_watchdog_t"))
colours = [((r.get("detect") or {}).get("repaint") or {}).get("new_area_distinct_colours") for r in ok]
manual = [r for r in norm if r["_label"].startswith(("E2back", "E2fwd"))]

values = {
    "TOTAL_ALL": str(len(valid)),
    "TOTAL_PRE": str(len(pre)),
    "TOTAL_NORM": str(len(norm)),
    "UPPER_PRE": "%.1f" % (300.0 / len(pre)),
    "STEP_COUNT": "%d of %d" % (len(late), len(pre_tor)),
    "STEP_RANGE": "by %s, %s after the browser started (%s without the CPU cap)" % (
        span(back, " s"), span([round(a) for a in after], " s"), span([round(a) for a in after_nocap], " s")),
    "FWDBACK_N": str(len(manual)),
    "WATCHDOG_KILLS": "%d of %d" % (kills, len(pre)),
    "HEALTHY_N": str(len(ok)),
    "MIN_COLOURS": str(min(c for c in colours if c is not None)),
    "LATE_STEPS": "%d of %d" % (len(late), len(pre_tor)),
    "LATE_RANGE": "%s back, %s after start" % (span(back, " s"), span([round(a) for a in after], " s")),
}
table = subprocess.run(["python3", os.path.join(L, "scripts", "tbf_table.py"), LOGS],
                       capture_output=True, text=True, check=True).stdout
values["RATES_TABLE"] = table.split("\n\nTOTAL")[0].strip()
print(json.dumps({k: v for k, v in values.items() if k != "RATES_TABLE"}, indent=1))
print("frozen:", len(frozen))
if frozen:
    sys.exit("a launch was judged frozen; stop and look before filling texts")

for path in sys.argv[1:]:
    text = open(path).read()
    for key in sorted(values, key=len, reverse=True):
        text = text.replace(key, values[key])
    open(path, "w").write(text)
    print("filled", path)
