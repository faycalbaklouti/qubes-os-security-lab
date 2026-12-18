#!/usr/bin/python3
"""Print the result tables of the proof page from the raw JSON files.

usage: summarize.py <proof folder>

Pools every run of an arm (all sessions or rounds), and prints the median
and the range of each measurement in milliseconds, with the call counts of
one load. The output is Markdown: a title line, then a table.
"""
import glob
import json
import os
import statistics
import sys

results = os.path.join(sys.argv[1], "results")


def load(path):
    with open(path) as f:
        return json.load(f)


def stat(samples):
    return "{:.0f} ({:.0f}-{:.0f})".format(statistics.median(samples), min(samples), max(samples))


def sorts(calls):
    return calls.get("app.py:vms", 0), calls.get("vm/qubesvm.py:__lt__", 0)


def before_the_change(lab):
    print("Before the change: installed qubes-core-dom0-4.4.1-1.99 (R4.4 lab)\n")
    print("| scene | restart | stop | start | first answer | load in-process |")
    print("|---|---|---|---|---|---|")
    for label, scene in (
        ("base", "16 qubes"),
        ("n116", "116 qubes, 100 never started"),
        ("n116d", "116 qubes, all known to libvirt"),
        ("n316d", "316 qubes, all known to libvirt"),
    ):
        r = load(os.path.join(lab, "restart-%s.json" % label))
        i = load(os.path.join(lab, "inproc-%s.json" % label))
        parts = [stat([run[p] for run in r["runs"]]) for p in ("total", "stop", "start", "answer")]
        print("| {} | {} | {} |".format(scene, " | ".join(parts), stat(i["load_ms"]["samples"])))


def installed_package_ab(lab, where):
    for suffix, qubes in (("", 316), ("-n116", 116)):
        if not glob.glob(os.path.join(lab, "restart-stock-a%s.json" % suffix)):
            continue
        print("\nInstalled-package A/B, {} qubes, all known to libvirt ({})\n".format(qubes, where))
        print("| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |")
        print("|---|---|---|---|---|---|---|")
        for arm in ("stock", "pr"):
            restart, start, loads, counts, pkgs = [], [], [], set(), set()
            for s in ("a", "b"):
                r = load(os.path.join(lab, "restart-%s-%s%s.json" % (arm, s, suffix)))
                i = load(os.path.join(lab, "inproc-%s-%s%s.json" % (arm, s, suffix)))
                restart += [run["total"] for run in r["runs"]]
                start += [run["start"] for run in r["runs"]]
                loads += i["load_ms"]["samples"]
                counts.add(sorts(i["calls_during_one_load"]))
                pkgs.add(r["package"])
            (n_sorts, n_lt), = counts
            print("| {} ({}) | 2 x 20 restarts, 2 x 10 loads | {} | {} | {} | {} | {} |".format(
                arm, ", ".join(sorted(pkgs)), stat(restart), stat(start), stat(loads), n_sorts, n_lt))


def offline_load_ab(folder, where):
    print("\nA/B of the load of a qubes.xml copy in offline mode ({})\n".format(where))
    print("| qubes | arm | loads | load | sorts per load | `QubesVM.__lt__` calls per load |")
    print("|---|---|---|---|---|---|")
    for qubes in (16, 116, 316):
        for arm in ("stock", "fix"):
            files = sorted(glob.glob(os.path.join(folder, "bm-%s-%d-r*.json" % (arm, qubes))))
            if not files:
                continue
            samples, counts = [], set()
            for path in files:
                j = load(path)
                samples += j["load_ms"]["samples"]
                counts.add(sorts(j["calls_during_one_load"]))
            (n_sorts, n_lt), = counts
            print("| {} | {} | {} in {} rounds | {} | {} | {} |".format(
                qubes, arm, len(samples), len(files), stat(samples), n_sorts, n_lt))


before_the_change(os.path.join(results, "lab"))
installed_package_ab(os.path.join(results, "lab"), "R4.4 lab")
installed_package_ab(os.path.join(results, "lab-r43"), "R4.3 lab")
offline_load_ab(os.path.join(results, "bare-metal"), "R4.3 bare metal")
offline_load_ab(os.path.join(results, "lab-r44-load"), "R4.4 lab")
