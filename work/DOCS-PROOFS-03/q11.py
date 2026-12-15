
import json, os
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
d = json.load(open(os.path.join(S, "QubesOS__qubes-core-admin-linux__255.json")))
c = d.get("comments")
nodes = c.get("nodes", []) if isinstance(c, dict) else (c or [])
for n in nodes:
    print({k: n.get(k) for k in ("url","id","databaseId","createdAt")}, (n.get("author") or {}).get("login"))
