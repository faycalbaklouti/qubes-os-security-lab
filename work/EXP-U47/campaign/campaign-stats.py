#!/usr/bin/env python3
import glob
import os
import re
import sys
from datetime import datetime

U = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("EXPU47_ROOT", "/srv/e2e/u47")
ts = lambda s: datetime.strptime(s, "%Y-%m-%dT%H:%M:%SZ")


def parse_fuzz_log(path):
    runs = []
    cur = None
    for line in open(path, errors="replace"):
        if "INFO: -fork=1:" in line or "INFO: Running with entropic" in line:
            if cur is not None:
                runs.append(cur)
            cur = {"execs": 0, "time": 0, "jobs": 0, "cov": 0, "ft": 0}
        m = re.match(r"#(\d+): cov: (\d+) ft: (\d+) corp: \d+ exec/s: \d+ oom/timeout/crash: \d+/\d+/\d+ time: (\d+)s job: (\d+)", line)
        if m:
            if cur is None:
                cur = {"execs": 0, "time": 0, "jobs": 0, "cov": 0, "ft": 0}
            cur["execs"] = int(m.group(1))
            cur["cov"] = int(m.group(2))
            cur["ft"] = int(m.group(3))
            cur["time"] = int(m.group(4))
            cur["jobs"] = int(m.group(5))
    if cur is not None:
        runs.append(cur)
    return runs


rows, tot_exec, tot_eff = [], 0, 0
for j in sorted(glob.glob(f"{U}/campaign/*/*/")):
    v, t = j.rstrip("/").split("/")[-2:]
    key = f"{v}/{t}"
    run_txt = open(j + "run.log").read()
    starts = re.findall(r"start (\S+) secs=(\d+)", run_txt)
    ends = re.findall(r"end (\S+) rc=(\d+)", run_txt)
    budget = sum(int(s[1]) for s in starts)
    wall = sum(int((ts(e[0]) - ts(s[0])).total_seconds()) for s, e in zip(starts, ends))
    rcs = ",".join(e[1] for e in ends) if ends else "running"
    runs = parse_fuzz_log(j + "fuzz.log") if os.path.exists(j + "fuzz.log") else []
    execs = sum(r["execs"] for r in runs)
    eff = sum(r["time"] for r in runs)
    jobs = sum(r["jobs"] for r in runs)
    cov = max((r["cov"] for r in runs), default=0)
    ft = max((r["ft"] for r in runs), default=0)
    arts = os.listdir(j + "artifacts") if os.path.isdir(j + "artifacts") else []
    c = lambda p: sum(1 for a in arts if re.fullmatch(p + r"-[0-9a-f]+", a))
    corp = len(os.listdir(j + "corpus")) if os.path.isdir(j + "corpus") else 0
    ended = "normal" if ends and wall < budget + 300 * len(starts) else ("running" if not ends else f"rc={rcs}")
    tot_exec += execs
    tot_eff += eff
    rows.append(
        f"| {key} | {len(starts)} | {budget} | {wall} | {ended} | {eff} | {jobs} | "
        f"{execs} | {execs // eff if eff else 0} | {corp} | {cov} | {ft} | "
        f"{c('crash')} | {c('timeout')} | {c('oom')} |"
    )

print("| job (build/target) | waves | budget s | wall s | how it ended | fuzz time s | jobs | execs | exec/s | corpus | cov | ft | crash | timeout | oom |")
print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
print("\n".join(rows))
print(f"\nTotal executions: {tot_exec:,}; total fuzzing time: {tot_eff} s ({tot_eff / 3600:.2f} job-hours).")
