#!/usr/bin/python3
import glob
import json
import os
import statistics
import subprocess

W = "/srv/lanes/REV-1046-BEN-20261218/work"
proof = os.path.join(W, "proofcopy")
results = os.path.join(proof, "results")


def cell(samples):
    return "{:.0f} ms ({:.0f}-{:.0f})".format(statistics.median(samples), min(samples), max(samples))


def restarts(arm, suffix):
    samples = []
    for session in ("a", "b"):
        with open(os.path.join(results, "lab", "restart-%s-%s%s.json" % (arm, session, suffix))) as f:
            samples += [run["total"] for run in json.load(f)["runs"]]
    assert len(samples) == 40
    return cell(samples)


def loads(folder, arm, qubes):
    samples = []
    for path in sorted(glob.glob(os.path.join(results, folder, "bm-%s-%d-r*.json" % (arm, qubes)))):
        with open(path) as f:
            samples += json.load(f)["load_ms"]["samples"]
    assert len(samples) == 50
    return cell(samples)


rows = ["| | R4.3 | R4.3 with this PR | R4.4 | R4.4 with this PR |", "|---|---|---|---|---|"]
for suffix, qubes in (("", 316), ("-n116", 116)):
    rows.append("| qubesd restart until the Admin API answers, {} qubes (40 runs per arm) | R43_{}_MAIN | R43_{}_PR | {} | {} |".format(
        qubes, qubes, qubes, restarts("stock", suffix), restarts("pr", suffix)))
for qubes in (316, 116, 16):
    rows.append("| load of qubes.xml, {} qubes (50 loads per arm) | {} | {} | {} | {} |".format(
        qubes, loads("bare-metal", "stock", qubes), loads("bare-metal", "fix", qubes),
        loads("lab-r44-load", "stock", qubes), loads("lab-r44-load", "fix", qubes)))
with open(os.path.join(W, "pr", "TABLE.md"), "w") as f:
    f.write("\n".join(rows) + "\n")

printed = subprocess.run(["python3", os.path.join(proof, "method", "summarize.py"), proof],
                         capture_output=True, text=True, check=True).stdout
blocks = printed.strip().split("\n\n")
sections = dict(zip(blocks[0::2], blocks[1::2]))
folds = (
    ("Restart and load in qubesd, nested Qubes OS 4.4", "all known to libvirt (R4.4 lab)"),
    ("Restart and load in qubesd, nested Qubes OS 4.3.2", None),
    ("Load of qubes.xml, bare metal Qubes OS 4.3.2", "offline mode (R4.3 bare metal)"),
    ("Load of qubes.xml, nested Qubes OS 4.4", "offline mode (R4.4 lab)"),
)
text = []
for summary, ending in folds:
    text += ["<details><summary>%s</summary>" % summary, "", "```", "$ python3 method/summarize.py .", "```", ""]
    if ending is None:
        text += ["R43_RESTART_FOLD", ""]
    else:
        titles = [t for t in sections if t.endswith(ending)]
        assert titles, summary
        for title in titles:
            text += [title, "", sections[title], ""]
    text += ["</details>", ""]
with open(os.path.join(W, "pr", "FOLDS.md"), "w") as f:
    f.write("\n".join(text))
print(open(os.path.join(W, "pr", "TABLE.md")).read())
print(open(os.path.join(W, "pr", "FOLDS.md")).read())
