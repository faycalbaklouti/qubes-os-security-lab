#!/usr/bin/env python3
"""EXP-U20 campaign statistics: one row per libFuzzer job, from run.log, fuzz.log and artifacts/."""
import glob, os, re
from datetime import datetime
D = "/srv/qubes-lab/runs/completion-20261212/EXP-U20"
waves = {}
for line in open(f"{D}/logs/waves.log"):
    m = re.match(r"== wave (\S+) start (\S+) secs=(\d+) jobs=(.*)", line)
    if m:
        for j in m.group(4).split():
            waves[j.replace(":", "/")] = (m.group(1), int(m.group(3)))
ts = lambda s: datetime.strptime(s, "%Y-%m-%dT%H:%M:%SZ")
rows, tot_exec, tot_eff = [], 0, 0
for j in sorted(glob.glob(f"{D}/campaign/*/*/")):
    v, t = j.rstrip("/").split("/")[-2:]
    key = f"{v}/{t}"
    run = open(j + "run.log").read()
    s = re.search(r"start (\S+) secs=(\d+)", run); e = re.search(r"end (\S+) rc=(\d+)", run)
    wall = int((ts(e.group(1)) - ts(s.group(1))).total_seconds())
    secs = int(s.group(2))
    stat = [l for l in open(j + "fuzz.log", errors="replace") if re.match(r"#\d+: cov:", l)]
    last = stat[-1] if stat else ""
    g = lambda pat: (re.search(pat, last) or [None, "0"])[1]
    execs, eff, jobs = int(g(r"#(\d+):")), int(g(r"time: (\d+)s")), int(g(r"job: (\d+)"))
    arts = os.listdir(j + "artifacts")
    c = lambda p: sum(1 for a in arts if re.fullmatch(p + r"-[0-9a-f]+", a))
    ended = "normal" if wall < secs + 300 else "killed at secs+600 (a worker hung)"
    tot_exec += execs; tot_eff += eff
    rows.append(f"| {key} | {waves.get(key, ('?',0))[0]} | {secs} | {wall} | {ended} | {eff} | {jobs} | {execs} | "
                f"{execs // eff if eff else 0} | {len(os.listdir(j + 'corpus'))} | {g(r'cov: (\d+)')} | {g(r'ft: (\d+)')} | "
                f"{c('crash')} | {c('timeout')} | {c('oom')} |")
print("| job (build/target) | wave | budget s | wall s | how it ended | last stats at s | jobs | execs | exec/s | corpus | cov | ft | crash | timeout | oom |")
print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
print("\n".join(rows))
print(f"\nTotal executions: {tot_exec:,}; sum of per-job fuzzing time up to the last stats line: {tot_eff} s ({tot_eff/3600:.1f} job-hours) on 8 shared cores.")
w = [l.strip() for l in open(f"{D}/logs/waves.log") if " start " in l or " end " in l or "CAMPAIGN-DONE" in l]
print("\nWaves (logs/waves.log):\n" + "\n".join("    " + x for x in w))
