
import json, os, glob, re, sys
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
out = {}
idx = json.load(open(os.path.join(S,"INDEX.json")))
out["taken_at"] = idx["taken_at"]
want = re.compile(r"qubes-core-admin/pull/(1000|1005|1006|1007|1010)$|qubes-core-admin-linux/pull/255$|qubes-issues/issues/(11407|11404|11373)$")
out["index"] = [it for it in idx["items"] if want.search(it.get("url",""))]
snap = {}
for name in ["QubesOS__qubes-core-admin__1000","QubesOS__qubes-core-admin__1005","QubesOS__qubes-core-admin__1006","QubesOS__qubes-core-admin__1007","QubesOS__qubes-core-admin__1010","QubesOS__qubes-core-admin-linux__255","QubesOS__qubes-issues__11407"]:
    p = os.path.join(S, name + ".json")
    try:
        d = json.load(open(p))
        keep = {}
        for k in ("url","title","state","isDraft","merged","mergedAt","closedAt","headRefOid","baseRefName","updatedAt","createdAt","labels","closingIssuesReferences"):
            if k in d: keep[k] = d[k]
        keep["commits"] = [(c.get("oid") or c.get("sha"), (c.get("messageHeadline") or c.get("message") or "")[:80], c.get("committedDate") or c.get("authoredDate")) for c in d.get("commits", [])]
        keep["comments"] = [(c.get("author",{}).get("login") if isinstance(c.get("author"),dict) else c.get("author"), c.get("createdAt"), (c.get("body") or "")[:1500]) for c in d.get("comments", [])]
        keep["reviews"] = [(r.get("author",{}).get("login") if isinstance(r.get("author"),dict) else r.get("author"), r.get("state"), r.get("submittedAt"), (r.get("body") or "")[:800], [((ic.get("path")), (ic.get("body") or "")[:600]) for ic in r.get("comments", [])]) for r in d.get("reviews", [])]
        keep["body"] = (d.get("body") or "")[:6000]
        keep["keys"] = sorted(d.keys())
        snap[name] = keep
    except Exception as e:
        snap[name] = {"ERR": str(e)}
out["snap"] = snap
q = {}
for pat in ["*1006*","*1007*","*1000*","*1005*","*1010*","*U9*","*JQ15*","*255*","*l01*","*lvm*"]:
    for d in ["items","claimed","done","held","verdicts","prejudge"]:
        for p in glob.glob(os.path.join(Q,d,pat)):
            try:
                q[os.path.relpath(p,Q)] = open(p, errors="replace").read()[:5000]
            except Exception as e:
                q[os.path.relpath(p,Q)] = "ERR %s" % e
out["queue"] = q
json.dump(out, open("/srv/qubes-lab/runs/completion-20261212/DOCS-PROOFS-03/facts2.json","w"), indent=1)
print("ok", len(out["index"]), len(q))
