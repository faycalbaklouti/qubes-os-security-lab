#!/usr/bin/python3
"""Time import of qubesd and one load of qubes.xml, with entry points read
per call (stock) or once per group (candidate), in a fresh process per run.

usage: ep_proto.py --store PATH [--runs N]   (runs both arms, interleaved)
       ep_proto.py --one stock|group --store PATH   (one measurement)
"""
import argparse
import importlib.metadata
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
import time


def one(arm, store):
    calls = [0]
    orig = importlib.metadata.entry_points

    def counted(**params):
        calls[0] += 1
        return orig(**params)

    cache = {}

    def per_group(**params):
        group = params["group"]
        if group not in cache:
            calls[0] += 1
            cache[group] = orig(group=group)
        if "name" in params:
            return cache[group].select(name=params["name"])
        return cache[group]

    importlib.metadata.entry_points = counted if arm == "stock" else per_group
    t0 = time.perf_counter()
    import qubes.tools.qubesd  # pylint: disable=unused-import,import-outside-toplevel
    import qubes  # pylint: disable=import-outside-toplevel
    t1 = time.perf_counter()
    app = qubes.Qubes(store)
    t2 = time.perf_counter()
    app.close()
    print(json.dumps({"arm": arm, "scans": calls[0], "import_ms": (t1 - t0) * 1000, "load_ms": (t2 - t1) * 1000}))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--store", required=True)
    ap.add_argument("--runs", type=int, default=20)
    ap.add_argument("--one")
    args = ap.parse_args()
    if args.one:
        one(args.one, args.store)
        return
    tmp = tempfile.mkdtemp(prefix="ep-")
    store = os.path.join(tmp, "qubes.xml")
    shutil.copy(args.store, store)
    res = {"stock": [], "group": []}
    for _ in range(args.runs):
        for arm in ("stock", "group"):
            out = subprocess.run([sys.executable, __file__, "--one", arm, "--store", store],
                                 check=True, capture_output=True, text=True).stdout
            res[arm].append(json.loads(out.strip().splitlines()[-1]))
    shutil.rmtree(tmp)
    for arm, rows in res.items():
        tot = [r["import_ms"] + r["load_ms"] for r in rows]
        imp = [r["import_ms"] for r in rows]
        print("{:6} scans {} import+load ms median {:.1f} (min {:.1f}, max {:.1f}); import alone {:.1f}".format(
            arm, rows[0]["scans"], statistics.median(tot), min(tot), max(tot), statistics.median(imp)))


if __name__ == "__main__":
    main()
