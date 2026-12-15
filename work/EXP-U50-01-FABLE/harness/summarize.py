#!/usr/bin/python3
import json
import os
import re
import sys

runs = sys.argv[1]
ARMS = [("stock", "stock"), ("workaround", "gui-override-redirect disabled")]
MODES = [("before", "before the call"), ("after", "after the prompt took focus")]


def read(path):
    try:
        with open(path) as f:
            return f.read()
    except FileNotFoundError:
        return ""


def trial(arm, mode, n):
    d = os.path.join(runs, arm, f"{mode}-{n}")
    if not os.path.isdir(d):
        return None
    try:
        with open(os.path.join(d, "check.json")) as f:
            check = json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        check = None
    filecopy = "\n".join(line for line in read(os.path.join(d, "policy.log")).splitlines()
                         if "qubes.Filecopy" in line)
    decisions = re.findall(r"allowed to \S+|denied", filecopy)
    files = read(os.path.join(d, "target-incoming.txt")).split()
    if not check or not check.get("samples"):
        return {"name": f"{arm}/{mode}-{n}", "error": read(os.path.join(d, "check.out")).strip()[-200:],
                "decisions": decisions, "files": files}
    last = check["samples"][-1]
    return {
        "name": f"{arm}/{mode}-{n}",
        "covered": check["covered_at_key"],
        "covered_max": check["covered_max"],
        "focused": last["dialog_active"],
        "closed": check["dialog_closed_by_key"],
        "since_active": last["since_active"],
        "decisions": decisions,
        "files": files,
    }


results = {(a, m): [t for t in (trial(a, m, n) for n in range(1, 21)) if t] for a, _ in ARMS for m, _ in MODES}

print("| Setting | Popup shown | Prompt fully covered at Enter | Prompt focused at Enter | Copy approved |")
print("|---|---|---|---|---|")
for a, alabel in ARMS:
    for m, mlabel in MODES:
        ts = results[(a, m)]
        ok = [t for t in ts if "error" not in t]
        n = len(ts)
        covered = sum(1 for t in ok if t["covered"] == 100.0)
        focused = sum(1 for t in ok if t["focused"])
        approved = sum(1 for t in ts if any(x.startswith("allowed") for x in t["decisions"]))
        print(f"| {alabel} | {mlabel} | {covered} of {n} | {focused} of {n} | {approved} of {n} |")

print()
for a, _ in ARMS:
    for m, _ in MODES:
        for t in results[(a, m)]:
            if "error" in t:
                print(f"{t['name']}: checker error {t['error']!r}; policy: {' '.join(t['decisions']) or 'none'}; "
                      f"vault-test got: {' '.join(t['files']) or 'nothing'}")
                continue
            print(f"{t['name']}: covered {t['covered']:.0f}% at Enter (max {t['covered_max']:.0f}%), "
                  f"prompt {'focused' if t['focused'] else 'not focused'}, "
                  f"{'closed' if t['closed'] else 'still open'} after Enter; "
                  f"policy: {' '.join(t['decisions']) or 'none'}; "
                  f"vault-test got: {' '.join(t['files']) or 'nothing'}")
