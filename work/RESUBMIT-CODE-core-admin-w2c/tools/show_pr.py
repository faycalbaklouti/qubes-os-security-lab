#!/usr/bin/env python3
import json, os, sys
OUT = sys.argv[1]
for n in [int(x) for x in sys.argv[2:]]:
    d = os.path.join(OUT, "PR-%d" % n, "live")
    pr = json.load(open(os.path.join(d, "pr.json")))
    print("#" * 100)
    print("PR #%d BODY (%d chars)" % (n, len(pr["body"] or "")))
    print(pr["body"])
    print("#" * 40, "PATCH")
    print(open(os.path.join(d, "pr.patch")).read())
