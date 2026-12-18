#!/usr/bin/python3
"""qubesd load benchmark, in a separate process on a copy of qubes.xml.

usage: inproc.py --store PATH --label NAME --out DIR [--runs N] [--offline]

  load     wall time of qubes.Qubes(<copy of store>): every load stage, with
           domain-load fired for every qube (one warm-up, then N timed runs)
  profile  cProfile of one more load: call counts of the VM ordering and
           lookup functions, top functions by cumulative and by own time
  loops    list(app.domains), app.domains[name], name in app.domains,
           app.domains[qid] on the loaded collection (median of 5 x 200)
  save     app.save() of the loaded collection to a scratch file

Prints a summary and writes <out>/<label>.json with every sample.
"""
import argparse
import cProfile
import hashlib
import io
import json
import os
import pstats
import shutil
import statistics
import sys
import tempfile
import time

import qubes

WATCHED = {
    "__lt__": "vm ordering (__lt__ of a VM class)",
    "vms": "VMCollection.vms (one sort of all qubes)",
    "__getitem__": "VMCollection.__getitem__",
    "__contains__": "VMCollection.__contains__",
}


def summary(samples):
    s = sorted(samples)
    return {
        "n": len(s),
        "min": round(s[0], 2),
        "median": round(statistics.median(s), 2),
        "max": round(s[-1], 2),
    }


def load(store, offline):
    t0 = time.perf_counter()
    app = qubes.Qubes(store, offline_mode=offline)
    return app, (time.perf_counter() - t0) * 1000.0


def profile_load(store, offline):
    prof = cProfile.Profile()
    prof.enable()
    app = qubes.Qubes(store, offline_mode=offline)
    prof.disable()
    stats = pstats.Stats(prof)
    counts = {}
    for (filename, _line, func), (_cc, ncalls, _tt, _ct, _callers) in stats.stats.items():
        if func not in WATCHED:
            continue
        if func == "__lt__" and "/qubes/vm/" not in filename:
            continue
        if func != "__lt__" and not filename.endswith("qubes/app.py"):
            continue
        key = "{}:{}".format(filename.split("/qubes/", 1)[-1], func)
        counts[key] = counts.get(key, 0) + ncalls
    tops = {}
    for order in ("cumulative", "tottime"):
        buf = io.StringIO()
        pstats.Stats(prof, stream=buf).sort_stats(order).print_stats(25)
        tops[order] = buf.getvalue()
    return app, counts, tops


def per_call_us(fn, number=200, repeat=5):
    samples = []
    for _ in range(repeat):
        t0 = time.perf_counter()
        for _ in range(number):
            fn()
        samples.append((time.perf_counter() - t0) * 1e6 / number)
    return round(statistics.median(samples), 2)


def loops(app):
    names = sorted(vm.name for vm in app.domains)
    last = names[-1]
    qid = max(app.domains.qids())
    return {
        "list(app.domains)": per_call_us(lambda: list(app.domains)),
        "app.domains[<last name>]": per_call_us(lambda: app.domains[last]),
        "<last name> in app.domains": per_call_us(lambda: last in app.domains),
        "app.domains[<qid>]": per_call_us(lambda: app.domains[qid]),
        "order": [vm.name for vm in app.domains][:5] + ["..."],
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--store", required=True)
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--runs", type=int, default=10)
    ap.add_argument("--offline", action="store_true")
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)

    tmp = tempfile.mkdtemp(prefix="inproc-")
    store = os.path.join(tmp, "qubes.xml")
    shutil.copy(args.store, store)
    with open(store, "rb") as f:
        sha = hashlib.sha256(f.read()).hexdigest()

    res = {
        "label": args.label,
        "store_sha256": sha,
        "offline": args.offline,
        "python": sys.version.split()[0],
        "qubes_module": os.path.dirname(qubes.__file__),
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "date": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    }

    app, _ = load(store, args.offline)
    res["qubes"] = len(app.domains)
    res["running"] = sum(1 for vm in app.domains if not args.offline and vm.is_running())
    app.close()

    samples = []
    for _ in range(args.runs):
        app, ms = load(store, args.offline)
        samples.append(ms)
        app.close()
    res["load_ms"] = {"samples": [round(s, 2) for s in samples], **summary(samples)}

    app, counts, tops = profile_load(store, args.offline)
    res["calls_during_one_load"] = counts
    res["profile_top25"] = tops
    res["loops_us"] = loops(app)

    t0 = time.perf_counter()
    app.save()
    res["save_ms"] = round((time.perf_counter() - t0) * 1000.0, 2)
    app.close()
    shutil.rmtree(tmp)

    with open(os.path.join(args.out, args.label + ".json"), "w") as f:
        json.dump(res, f, indent=1)
    print("== {label}: {qubes} qubes ({running} running), offline={offline}, python {python}".format(**res))
    print("   load ms: {}".format(summary(samples)))
    print("   calls during one load: {}".format(json.dumps(counts, sort_keys=True)))
    print("   loops us: {}".format(json.dumps(res["loops_us"])))
    print("   save ms: {}".format(res["save_ms"]))


if __name__ == "__main__":
    main()
