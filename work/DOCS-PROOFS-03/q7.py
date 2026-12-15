
import json, os, glob, re, sys
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
def nodes(x):
    if isinstance(x, dict): return x.get("nodes", [])
    return x or []
def login(a):
    return a.get("login") if isinstance(a, dict) else a
out = {}
for name in ["QubesOS__qubes-core-admin__1000","QubesOS__qubes-core-admin__1006","QubesOS__qubes-core-admin__1007","QubesOS__qubes-core-admin__1010","QubesOS__qubes-core-admin-linux__255","QubesOS__qubes-issues__11407"]:
    d = json.load(open(os.path.join(S, name + ".json")))
    keep = {k: d.get(k) for k in ("url","title","state","isDraft","baseRefName","headRefOid","headRefName","updatedAt","createdAt","mergeable")}
    keep["labels"] = [l.get("name") for l in nodes(d.get("labels"))]
    keep["closing"] = [c.get("url") for c in nodes(d.get("closingIssuesReferences"))]
    cs = []
    for c in nodes(d.get("commits")):
        c = c.get("commit", c)
        cs.append((c.get("oid"), (c.get("messageHeadline") or "")[:90], c.get("committedDate")))
    keep["commits"] = cs
    keep["comments"] = [(login(c.get("author")), c.get("createdAt"), (c.get("body") or "")[:2500]) for c in nodes(d.get("comments"))]
    keep["reviews"] = [(login(r.get("author")), r.get("state"), r.get("submittedAt"), (r.get("body") or "")[:1200], [((ic.get("path")), (ic.get("body") or "")[:800]) for ic in nodes(r.get("comments"))]) for r in nodes(d.get("reviews"))]
    keep["body"] = (d.get("body") or "")[:7000]
    out[name] = keep
json.dump(out, open("/srv/qubes-lab/runs/completion-20261212/DOCS-PROOFS-03/facts3.json","w"), indent=1)
print("ok")
