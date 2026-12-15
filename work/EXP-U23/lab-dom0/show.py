#!/usr/bin/python3
"""Print an EXP-U23 call log (calls-<tag>.jsonl) one call per line."""
import json
import sys

for line in open(sys.argv[1]):
    r = json.loads(line)
    if "m" not in r:
        print("#", json.dumps(r)[:400])
        continue
    if len(sys.argv) > 2 and sys.argv[2] == "--interesting" and not (r.get("viol") or r.get("power") or r.get("exp_names") or r.get("exp_uuids")):
        continue
    print(r.get("phase"), r["m"], repr(r.get("t")), repr(r.get("a")), r.get("cls"), r.get("dt"),
          r.get("viol") or "", r.get("power") or "", r.get("exp_names") or "", r.get("exp_uuids") or "",
          repr((r.get("ohead") or "")[:110]), repr((r.get("etail") or "")[-90:]))
