#!/usr/bin/python3
"""usage: summarize.py E2E_DIR: write E2E_DIR/summary.txt, one line per trial
of run.log, from each trial's check.json, policy.log and target-incoming.txt"""
import json
import os
import re
import sys

E2E = sys.argv[1]
TRIAL = re.compile(r"^(stock|fix)/(\S+)-(\d+): ")
ORDER = ["before", "after", "gone", "none", "none-escape"]


def trial_line(arm, mode, n):
    out = os.path.join(E2E, "runs", arm, "%s-%s" % (mode, n))
    check = json.load(open(os.path.join(out, "check.json")))
    policy = open(os.path.join(out, "policy.log")).read()
    decision = ("allowed to vault-test" if "allowed to vault-test" in policy
                else "denied" if "denied" in policy else "none")
    got = open(os.path.join(out, "target-incoming.txt")).read().split()
    result = "policy: %s; vault-test got: %s" % (decision,
                                                 " ".join(got) or "nothing")
    if mode == "gone":
        keys = []
        for key in check["keys"]:
            keys.append("Enter %.1f s after the popup was gone: %s" % (
                key["enter_after_gone"],
                "prompt closed" if key["dialog_closed"] else "prompt open"))
        return "%s/%s-%s: prompt covered, then the popup was gone; %s; %s" % (
            arm, mode, n, "; ".join(keys), result)
    key = "Escape" if mode == "none-escape" else "Enter"
    text = "%s/%s-%s: %d%% covered and %s at %s, prompt %s after it" % (
        arm, mode, n, round(check["covered_at_key"]),
        "focused" if check["dialog_active_in_all_samples"] else "NOT focused",
        key, "closed" if check["dialog_closed_by_key"] else "open")
    if check.get("dialog_closed_by_escape_after_it") is not None:
        text += ", then %s by Escape" % (
            "closed" if check["dialog_closed_by_escape_after_it"] else "not closed")
    return "%s; %s" % (text, result)


trials = []
for line in open(os.path.join(E2E, "run.log")):
    match = TRIAL.match(line)
    if match:
        arm, mode, n = match.groups()
        trials.append((arm, ORDER.index(mode), int(n), mode))
lines = [trial_line(arm, mode, n)
         for arm, _, n, mode in sorted(trials, key=lambda t: (t[0] != "stock", t[1], t[2]))]
with open(os.path.join(E2E, "summary.txt"), "w") as fp:
    fp.write("\n".join(lines) + "\n")
print("\n".join(lines))
