#!/bin/bash
D=/srv/qubes-lab/runs/completion-20261212/EXP-U41/pr1013
cd $D
H='Accept: application/vnd.github+json'
curl -s -m 40 -H "$H" -A exp-u41-lane -o search-ours.json 'https://api.github.com/search/issues?q=author:faycalbaklouti+sriov+OR+%22SR-IOV%22+OR+%22virtual+function%22&per_page=50'
curl -s -m 40 -H "$H" -A exp-u41-lane -o search-involves-1013.json 'https://api.github.com/search/issues?q=repo:QubesOS/qubes-core-admin+involves:faycalbaklouti+sriov&per_page=50'
curl -s -m 40 -H "$H" -A exp-u41-lane -o issue-11293.json 'https://api.github.com/repos/QubesOS/qubes-issues/issues/11293'
curl -s -m 40 -H "$H" -A exp-u41-lane -o issue-11293-comments.json 'https://api.github.com/repos/QubesOS/qubes-issues/issues/11293/comments?per_page=100'
curl -s -m 40 -H "$H" -A exp-u41-lane -o search-sriov-qubes.json 'https://api.github.com/search/issues?q=org:QubesOS+sriov+OR+%22SR-IOV%22&per_page=50&sort=updated'
python3 - <<'PY'
import json
for f in ("search-ours.json","search-involves-1013.json","search-sriov-qubes.json"):
    d=json.load(open(f))
    print("==", f, "total", d.get("total_count"), d.get("message",""))
    for i in d.get("items",[])[:50]:
        print("  ", i["repository_url"].split("repos/")[1]+"#"+str(i["number"]), i["state"], i["user"]["login"], "|", i["title"][:110], "| updated", i["updated_at"])
i=json.load(open("issue-11293.json"))
print("== qubes-issues#11293:", i.get("title"), "|", i.get("state"), "| by", i.get("user",{}).get("login"), "| created", i.get("created_at"), "| comments", i.get("comments"), "| labels", [l["name"] for l in i.get("labels",[])])
print((i.get("body") or "")[:3000])
for c in json.load(open("issue-11293-comments.json")):
    print("--- ", c["user"]["login"], c["author_association"], c["created_at"]); print(c["body"][:2500])
PY
