#!/usr/bin/env python3
import re
import subprocess
import sys

REPO = "/srv/lanes/DOCS-PROOFS-08-A2/tracker"
BASE = open("/srv/lanes/DOCS-PROOFS-08-A2/BASE.txt").read().strip()
FILES = [l.strip() for l in open("/srv/lanes/DOCS-PROOFS-08-A2/FILES.txt") if l.strip()]
WORDS = ["ksm", "unsigned", "signed", "not tested", "not run", "untested", "not covered", "draft", "not a qubes os run",
         "container", "bare-metal", "bare metal", "nested", "live", "mock", "harness", "simulat", "regression",
         "retract", "refuted", "wrong", "not reproduced", "not verified", "unknown", "held", "closed", "merged",
         "security", "no security impact"]


def count(text, word):
    return len(re.findall(re.escape(word), text.lower()))


bad = 0
for f in FILES:
    old = subprocess.run(["git", "-C", REPO, "show", "%s:%s" % (BASE, f)], capture_output=True, text=True, check=True).stdout
    new = open("%s/%s" % (REPO, f), encoding="utf-8").read()
    lost = ["%s %d->%d" % (w, count(old, w), count(new, w)) for w in WORDS if count(old, w) > 0 and count(new, w) == 0]
    if lost:
        bad += 1
        print("%-75s %s" % (f.split("/")[1], ", ".join(lost)))
print("pages with a keyword that vanished: %d" % bad)
sys.exit(0)
