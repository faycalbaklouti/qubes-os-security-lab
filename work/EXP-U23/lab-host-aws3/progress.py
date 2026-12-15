#!/usr/bin/python3
"""Count calls, invariant violations and out-of-scope name exposure per source and phase in EXP-U23 call logs."""
import collections
import json
import sys

calls, viol, expo, cls = collections.Counter(), collections.Counter(), collections.Counter(), collections.defaultdict(collections.Counter)
for path in sys.argv[1:]:
    for line in open(path):
        r = json.loads(line)
        if "m" not in r or r.get("cls") == "skipped-unsafe":
            continue
        k = (r["src"], r.get("phase"))
        calls[k] += 1
        viol[k] += bool(r.get("viol"))
        expo[k] += bool(r.get("exp_names") or r.get("exp_uuids"))
        cls[k][r.get("cls")] += 1
for k in sorted(calls):
    print(k, "calls", calls[k], "violations", viol[k], "exposure", expo[k], dict(cls[k]))
