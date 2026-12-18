
import json, os
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
names = ["BawdyAnarchist__quBSD__13","BawdyAnarchist__quBSD__14","Gizooyx__qubes-os-helper__1","Gizooyx__qubes-os-helper__2","Kicksecure__open-link-confirmation__5","Kicksecure__open-link-confirmation__6","Kicksecure__privleap__11","Kicksecure__sdwdate__60","Kicksecure__systemcheck__7","Kicksecure__systemcheck__8","QubesOS__qubes-anaconda__43","QubesOS__qubes-issues__11406","QubesOS__qubes-antievilmaid__49","QubesOS__qubes-antievilmaid__50","QubesOS__qubes-issues__11394","QubesOS__qubes-issues__11398"]
first = True
for n in names:
    p = os.path.join(S, n + ".json")
    if not os.path.exists(p):
        print("MISSING", n); continue
    d = json.load(open(p))
    if first:
        first = False
    print("=====", n, d.get("state"), d.get("isDraft"), "head", (d.get("headRefOid") or "")[:12], "updated", d.get("updatedAt"), "merged", d.get("mergedAt"), "closed", d.get("closedAt"))
    for c in ((d.get("commits") or {}).get("nodes") or [])[-3:]:
        c2 = c.get("commit", c)
        print("   commit", (c2.get("oid") or "")[:12], (c2.get("messageHeadline") or "")[:90])
    for c in ((d.get("comments") or {}).get("nodes") or []):
        a = (c.get("author") or {}).get("login")
        print("   comment", a, c.get("createdAt"), (c.get("body") or "").replace("\n"," ")[:260])
    for r in ((d.get("reviews") or {}).get("nodes") or []):
        a = (r.get("author") or {}).get("login")
        print("   review", a, r.get("state"), r.get("submittedAt"), (r.get("body") or "").replace("\n"," ")[:200])

    for f in ((d.get("files") or {}).get("nodes") or []):
        print("   file", f.get("path"), "+%s -%s" % (f.get("additions"), f.get("deletions")))
    for t in ((d.get("timelineItems") or {}).get("nodes") or []):
        print("   timeline", json.dumps(t)[:200])
