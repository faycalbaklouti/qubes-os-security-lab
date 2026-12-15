#!/usr/bin/env python3
import json, sys
d = json.load(open(sys.argv[1]))
print("ROWS")
for r in d["rows"]:
    print("%s\t%s\t%s\t%s\t%s\t%s\t%s" % (r["repo"], r["sha"][:12], r["cdate"], r["adate"], r["author"], r["via"], r["subject"]))
print("META for vchan and any repo whose remote ref moved on/after 2026-12-12")
for m in d["meta"]:
    rl = m.get("reflog") or []
    recent = [l for l in rl if "2026-12-12" in l or "2026-12-13" in l or "2026-12-14" in l]
    if "vchan" in m["repo"] or recent:
        print(m["repo"], m.get("default"), m.get("tip", "")[:12], m.get("tip_date"), m.get("url"))
        for l in rl:
            print("    ", l)
import collections, datetime
c = collections.Counter()
for m in d["meta"]:
    t = m.get("fetch_head_mtime")
    c[datetime.datetime.utcfromtimestamp(t).strftime("%Y-%m-%dT%H") if t else "none"] += 1
print("FETCH_HEAD mtime histogram (UTC hour):", sorted(c.items()))
print("defaults:", sorted(collections.Counter(m.get("default") for m in d["meta"]).items(), key=lambda x: str(x[0])))
