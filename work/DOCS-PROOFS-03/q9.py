
import json, os
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
idx = json.load(open(os.path.join(S,"INDEX.json")))
print("taken_at", idx.get("taken_at"))
import re
want = re.compile(r"(qubes-core-admin-client/pull/(545|546|547|548))|(qubes-core-admin-linux/pull/(246|250|251|253|254|255))|(qubes-core-admin/pull/(1000|1005|1006|1007|1010|1013))")
for it in idx.get("items", []):
    if want.search(it.get("url","")):
        print(json.dumps({k: it.get(k) for k in ("url","type","state","title","updatedAt","isDraft","merged","file")}))
