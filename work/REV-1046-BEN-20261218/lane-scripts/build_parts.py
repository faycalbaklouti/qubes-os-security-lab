#!/usr/bin/python3
"""Build the Testing table and the trace folds of the #1046 body from the proof folder.

usage: build_parts.py <proof folder> <out dir>

Writes TABLE.md (one row per measurement, before and after for each release), FOLDS.md
(the four folds of decisive lines, each the summarize.py command and the sections it prints)
and R43TABLE.md (the R4.3 lab's table for the proof page), so no number is typed by hand.
"""
import glob
import json
import os
import statistics
import subprocess
import sys

proof, out_dir = sys.argv[1], sys.argv[2]
results = os.path.join(proof, "results")


def load(path):
    with open(path) as f:
        return json.load(f)


def cell(samples):
    return "{:.0f} ms ({:.0f}-{:.0f})".format(statistics.median(samples), min(samples), max(samples))


def restarts(lab, arm, suffix):
    samples = []
    for session in ("a", "b"):
        samples += [run["total"] for run in load(os.path.join(lab, "restart-%s-%s%s.json" % (arm, session, suffix)))["runs"]]
    assert len(samples) == 40, (lab, arm, suffix, len(samples))
    return cell(samples)


def loads(folder, arm, qubes):
    samples = []
    for path in sorted(glob.glob(os.path.join(folder, "bm-%s-%d-r*.json" % (arm, qubes)))):
        samples += load(path)["load_ms"]["samples"]
    assert len(samples) == 50, (folder, arm, qubes, len(samples))
    return cell(samples)


lab44, lab43 = os.path.join(results, "lab"), os.path.join(results, "lab-r43")
bm43, lab44load = os.path.join(results, "bare-metal"), os.path.join(results, "lab-r44-load")
rows = ["| | R4.3 | R4.3 with this PR | R4.4 | R4.4 with this PR |", "|---|---|---|---|---|"]
for suffix, qubes in (("", 316), ("-n116", 116)):
    rows.append("| qubesd restart until the Admin API answers, {} qubes (40 runs per arm) | {} | {} | {} | {} |".format(
        qubes, restarts(lab43, "stock", suffix), restarts(lab43, "pr", suffix),
        restarts(lab44, "stock", suffix), restarts(lab44, "pr", suffix)))
for qubes in (316, 116, 16):
    rows.append("| load of qubes.xml, {} qubes (50 loads per arm) | {} | {} | {} | {} |".format(
        qubes, loads(bm43, "stock", qubes), loads(bm43, "fix", qubes),
        loads(lab44load, "stock", qubes), loads(lab44load, "fix", qubes)))
with open(os.path.join(out_dir, "TABLE.md"), "w") as f:
    f.write("\n".join(rows) + "\n")


def counts(calls):
    return calls.get("app.py:vms", 0), calls.get("vm/qubesvm.py:__lt__", 0)


r43 = ["| qubes | arm | restart | start | load | sorts per load | `QubesVM.__lt__` calls per load |",
       "|---|---|---|---|---|---|---|"]
for suffix, qubes in (("", 316), ("-n116", 116)):
    for arm, name in (("stock", "release4.3"), ("pr", "with the fix")):
        total, start, loaded, seen = [], [], [], set()
        for session in ("a", "b"):
            runs = load(os.path.join(lab43, "restart-%s-%s%s.json" % (arm, session, suffix)))["runs"]
            total += [run["total"] for run in runs]
            start += [run["start"] for run in runs]
            inproc = load(os.path.join(lab43, "inproc-%s-%s%s.json" % (arm, session, suffix)))
            loaded += inproc["load_ms"]["samples"]
            seen.add(counts(inproc["calls_during_one_load"]))
        assert len(total) == 40 and len(loaded) == 20 and len(seen) == 1, (arm, suffix)
        (n_sorts, n_lt), = seen
        r43.append("| {} | {} | {} | {} | {} | {} | {} |".format(
            qubes, name, cell(total).replace(" ms", ""), cell(start).replace(" ms", ""),
            cell(loaded).replace(" ms", ""), n_sorts, n_lt))
with open(os.path.join(out_dir, "R43TABLE.md"), "w") as f:
    f.write("\n".join(r43) + "\n")

printed = subprocess.run(["python3", os.path.join(proof, "method", "summarize.py"), proof],
                         capture_output=True, text=True, check=True).stdout
blocks = printed.strip().split("\n\n")
sections = dict(zip(blocks[0::2], blocks[1::2]))
folds = (
    ("Restart and load in qubesd, nested Qubes OS 4.4", "all known to libvirt (R4.4 lab)"),
    ("Restart and load in qubesd, nested Qubes OS 4.3.2", "all known to libvirt (R4.3 lab)"),
    ("Load of qubes.xml, bare metal Qubes OS 4.3.2", "offline mode (R4.3 bare metal)"),
    ("Load of qubes.xml, nested Qubes OS 4.4", "offline mode (R4.4 lab)"),
)
text = []
for summary, ending in folds:
    titles = [t for t in sections if t.endswith(ending)]
    assert titles, summary
    text += ["<details><summary>%s</summary>" % summary, "", "```", "$ python3 method/summarize.py .", "```", ""]
    for title in titles:
        text += [title, "", sections[title], ""]
    text += ["</details>", ""]
with open(os.path.join(out_dir, "FOLDS.md"), "w") as f:
    f.write("\n".join(text))
print("WROTE", os.path.join(out_dir, "TABLE.md"), os.path.join(out_dir, "FOLDS.md"))
