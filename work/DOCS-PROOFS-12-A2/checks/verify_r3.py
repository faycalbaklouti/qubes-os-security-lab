#!/usr/bin/env python3
import re
import subprocess
import sys

summary, reviewed, tracker = sys.argv[1], sys.argv[2], sys.argv[3]
rejected = {int(x) for x in sys.argv[4].split(",")}
text = open(summary).read()
cuts = re.findall(r'^- (DELETE|REPLACE) "(.+?)"(?: WITH "(.*?)")?$', text.split("### Cuts", 1)[1].split("### Reader", 1)[0], re.M)
lines = open(reviewed).read().splitlines()
applied = 0
for n, (kind, old, new) in enumerate(cuts, 1):
    if n in rejected:
        continue
    hits = [i for i, ln in enumerate(lines) if ln.startswith("+") and old in ln]
    if len(hits) != 1 or lines[hits[0]].count(old) != 1:
        sys.exit("cut %d: old text found on %d added lines" % (n, len(hits)))
    i = hits[0]
    lines[i] = lines[i].replace(old, "" if kind == "DELETE" else new, 1)
    if kind == "DELETE":
        lines[i] = re.sub(r"  +", " ", lines[i]).replace("+ ", "+", 1) if lines[i].startswith("+ ") else re.sub(r"  +", " ", lines[i])
    applied += 1
patch = "\n".join(lines) + "\n"
current = subprocess.run(["git", "-C", tracker, "diff"], capture_output=True, text=True, check=True).stdout


def body(p):
    return [ln for ln in p.splitlines() if not ln.startswith(("index ", "@@"))]


a, b = body(patch), body(current)
print("cuts: %d, applied: %d, rejected: %s" % (len(cuts), applied, sorted(rejected)))
if a == b:
    print("IDENTICAL: the current diff is the reviewed diff plus exactly the applied cut texts")
else:
    import difflib
    for ln in list(difflib.unified_diff(a, b, "reviewed+cuts", "current", lineterm="", n=0))[:60]:
        print(ln)
