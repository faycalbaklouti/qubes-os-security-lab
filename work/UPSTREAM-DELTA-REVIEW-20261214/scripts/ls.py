#!/usr/bin/env python3
import json, sys, collections
d = json.load(open(sys.argv[1]))
hosts = collections.Counter()
for m in d["meta"]:
    u = m.get("url") or ""
    h = u.split("//")[-1].split("/")[0] if "//" in u else u.split(":")[0]
    hosts[h] += 1
print("hosts:", dict(hosts))
for m in d["meta"]:
    print("%-42s %-12s %s %s %s" % (m["repo"], m.get("default"), (m.get("tip") or "")[:10], (m.get("tip_date") or "")[:10], (m.get("url") or "").replace("https://github.com/", "gh:")))
