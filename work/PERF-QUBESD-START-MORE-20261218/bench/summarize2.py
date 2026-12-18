#!/usr/bin/python3
"""Print the result tables of the proof pages from the raw results.

usage: summarize2.py <lab results dir> <bm-ab.log>...

Lab: every restart of an arm in all rounds pooled (restart2.py JSON files of
the ab-<set> directories): median and range of the time until the Admin API
answers, the dom0 load before the runs, and the call counts and functional
checks of checks.sh (each arm's files compared with the first arm's).
Import and load: the runs of bm-ab2.sh per size and arm, one table per log (R4.4 lab or R4.3 bare metal): median and
range of import plus load, and the counts of the counting run.
"""
import collections
import filecmp
import glob
import json
import os
import statistics
import sys

lab, bm_logs = sys.argv[1], sys.argv[2:]


def stat(samples):
    return "{:.0f} ({:.0f}-{:.0f})".format(statistics.median(samples), min(samples), max(samples))


for set_dir in sorted(glob.glob(os.path.join(lab, "ab-*"))):
    name = os.path.basename(set_dir)
    runs = collections.defaultdict(list)
    loads = collections.defaultdict(list)
    for path in glob.glob(os.path.join(set_dir, "restart-*.json")):
        with open(path) as f:
            data = json.load(f)
        arm = data["label"].split("-")[-2]
        runs[arm] += [r["total"] for r in data["runs"]]
        loads[arm] += [r["load1"] for r in data["runs"]]
    print("\n## {}: qubesd restart until the Admin API answers, {} qubes\n".format(name, data["qubes"]))
    print("| arm | restarts | median (min-max) ms | dom0 load before a run |")
    print("|---|---|---|---|")
    for arm in runs:
        print("| {} | {} | {} | {:.2f}-{:.2f} |".format(arm, len(runs[arm]), stat(runs[arm]), min(loads[arm]), max(loads[arm])))
    checks = sorted(glob.glob(os.path.join(set_dir, "checks-*")))
    if checks:
        ref = checks[0]
        print("\nFunctional checks against {}:".format(os.path.basename(ref)))
        for other in checks[1:]:
            same = []
            for fname in ("qvm-ls.txt", "admin.vm.List.txt", "admin.vmclass.List.txt", "admin.deviceclass.List.txt",
                          "admin.pool.ListDrivers.txt", "admin-methods.txt", "qubes-xml-canon.txt", "netvm-loop.txt"):
                a, b = os.path.join(ref, fname), os.path.join(other, fname)
                if os.path.exists(a) and os.path.exists(b):
                    same.append("{} {}".format(fname, "same" if filecmp.cmp(a, b, shallow=False) else "DIFFERENT"))
            print("- {}: {}".format(os.path.basename(other), ", ".join(same)))
        for c in checks:
            with open(os.path.join(c, "start-stop.txt")) as f:
                tail = " | ".join(l.strip() for l in f.read().splitlines() if "hello" in l or "exit=" in l or "tracebacks" in l)
            print("- {} start/stop: {}".format(os.path.basename(c), tail))
            with open(os.path.join(c, "counts.txt")) as f:
                print("  counts: " + "; ".join(l.strip() for l in f))

for bm_log in bm_logs:
    rows = collections.defaultdict(list)
    counts = {}
    head = []
    failed = collections.Counter()
    for line in open(bm_log):
        if line.startswith("run "):
            parts = line.rstrip("\n").split(" ", 5)
            if len(parts) < 6 or not parts[5].startswith("{"):
                failed[(int(parts[2]), parts[1])] += 1
                continue
            _, arm, n, _r, _load, js = parts
            d = json.loads(js)
            rows[(int(n), arm)].append((d["import_ms"] + d["load_ms"], d["import_ms"], d["load_ms"]))
        elif line.startswith("count "):
            _, arm, n, js = line.split(" ", 3)
            counts[(int(n), arm)] = json.loads(js)["counts"]
        elif line.startswith("==") or line.startswith("cpu") or line.startswith("SWAP") or line.startswith("running"):
            head.append(line.strip())
    print("\n## Import of qubesd plus one offline load, fresh process per run ({})\n".format(bm_log))
    print("\n".join(head))
    if failed:
        print("runs that printed no result (left out): " + ", ".join("{} qubes {}: {}".format(n, a, c) for (n, a), c in sorted(failed.items())))
    print("\n| qubes | arm | runs | import + load ms | import ms | load ms | entry point reads | sorts | get_vms_connected_to |")
    print("|---|---|---|---|---|---|---|---|---|")
    for (n, arm), vals in sorted(rows.items(), key=lambda kv: (kv[0][0], list(dict.fromkeys(a for _, a in rows)).index(kv[0][1]))):
        c = counts.get((n, arm), {})
        print("| {} | {} | {} | {} | {:.0f} | {:.0f} | {} | {} | {} |".format(
            n, arm, len(vals), stat([v[0] for v in vals]), statistics.median(v[1] for v in vals),
            statistics.median(v[2] for v in vals), c.get("entry_points"), c.get("vms"), c.get("get_vms_connected_to")))
