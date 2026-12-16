#!/usr/bin/env python3
"""Build the campaign and coverage tables from the campaign logs and llvm-cov summaries."""
import glob
import json
import os
import re
import sys

camp, cov, out = sys.argv[1], sys.argv[2], sys.argv[3]
stat_re = re.compile(r"#(\d+): cov: (\d+) ft: (\d+) corp: (\d+) exec/s: (\d+) "
                     r"oom/timeout/crash: (\d+)/(\d+)/(\d+) time: (\d+)s")
rows = []
for log in sorted(glob.glob(os.path.join(camp, "logs", "*.log"))):
    name = os.path.basename(log)[:-4]
    head, last, start = {}, None, ""
    with open(log, errors="replace") as f:
        for line in f:
            if line.startswith("# qrexec-fuzz campaign"):
                head = dict(kv.split("=", 1) for kv in line.split()[3:] if "=" in kv)
            elif line.startswith("# start="):
                start = line.split()[1].split("=", 1)[1]
                core = line.split("core=")[1].split()[0]
                head["core"] = core
            m = stat_re.search(line)
            if m:
                last = m
    artifacts = len(os.listdir(os.path.join(camp, "crashes", name)))
    if last:
        execs, c, ft, corp, eps, o, t, cr, secs = last.groups()
        rows.append((name, head.get("core", "?"), start, int(secs), int(execs), int(c), int(ft), int(corp),
                     f"{o}/{t}/{cr}", artifacts))

with open(os.path.join(out, "campaign-table.md"), "w") as f:
    f.write("| Campaign | Core | Start (UTC) | Time | Executions | Edges (cov) | Features | Corpus | OOM/timeout/crash | Artifacts |\n")
    f.write("|---|---|---|---|---|---|---|---|---|---|\n")
    for r in rows:
        f.write(f"| {r[0]} | {r[1]} | {r[2]} | {r[3] // 60} min | {r[4]:,} | {r[5]} | {r[6]} | {r[7]} | {r[8]} | {r[9]} |\n")
    total_execs = sum(r[4] for r in rows)
    total_core_min = sum(r[3] for r in rows) // 60
    f.write(f"\nTotal: {total_execs:,} executions in {total_core_min} core-minutes.\n")

with open(os.path.join(out, "coverage-table.md"), "w") as f:
    f.write("| Harness | Source file | Lines covered | Functions covered | Branches covered |\n")
    f.write("|---|---|---|---|---|\n")
    for summ in sorted(glob.glob(os.path.join(cov, "*", "summary.json"))):
        name = os.path.basename(os.path.dirname(summ))
        try:
            data = json.load(open(summ))["data"][0]
        except (OSError, ValueError, KeyError, IndexError):
            continue
        for fe in data["files"]:
            s = fe["summary"]
            fn = re.sub(r"^/srv/audit/qrexec-fuzz/work/(wt|build-cov|src|vchan-src)/", "", fe["filename"])
            br = s.get("branches", {"covered": 0, "count": 0})
            f.write(f"| {name} | `{fn}` | {s['lines']['covered']}/{s['lines']['count']} "
                    f"({s['lines']['percent']:.0f}%) | {s['functions']['covered']}/{s['functions']['count']} | "
                    f"{br['covered']}/{br['count']} |\n")
print(open(os.path.join(out, "campaign-table.md")).read())
print(open(os.path.join(out, "coverage-table.md")).read())
