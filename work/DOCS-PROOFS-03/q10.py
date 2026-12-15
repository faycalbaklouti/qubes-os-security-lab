
import json, os
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
def nodes(x):
    if isinstance(x, dict): return x.get("nodes", [])
    return x or []
def login(a):
    return a.get("login") if isinstance(a, dict) else a
names = ["QubesOS__qubes-core-admin-client__545","QubesOS__qubes-core-admin-client__546","QubesOS__qubes-core-admin-client__547","QubesOS__qubes-core-admin-client__548",
 "QubesOS__qubes-core-admin-linux__250","QubesOS__qubes-core-admin-linux__251","QubesOS__qubes-core-admin-linux__253","QubesOS__qubes-core-admin-linux__254","QubesOS__qubes-core-admin-linux__255",
 "QubesOS__qubes-core-admin__1000","QubesOS__qubes-core-admin__1006","QubesOS__qubes-core-admin__1007","QubesOS__qubes-core-admin__1010"]
CUT = "2026-12-14T19:00:00Z"
for n in names:
    p = os.path.join(S, n + ".json")
    if not os.path.exists(p):
        print("##", n, "MISSING"); continue
    d = json.load(open(p))
    cs = []
    for c in nodes(d.get("commits")):
        c = c.get("commit", c)
        cs.append(((c.get("oid") or "")[:12], c.get("committedDate")))
    print("##", n, "| state", d.get("state"), "| draft", d.get("isDraft"), "| head", (d.get("headRefOid") or "")[:12], "| updated", d.get("updatedAt"), "| mergedAt", d.get("mergedAt"), "| closedAt", d.get("closedAt"))
    print("   commits", cs)
    print("   labels", [l.get("name") for l in nodes(d.get("labels"))])
    for c in nodes(d.get("comments")):
        if (c.get("createdAt") or "") >= CUT or (c.get("updatedAt") or "") >= CUT:
            print("   COMMENT", login(c.get("author")), c.get("createdAt"), c.get("updatedAt"), repr((c.get("body") or "")[:700]))
    for r in nodes(d.get("reviews")):
        if (r.get("submittedAt") or "") >= CUT:
            print("   REVIEW", login(r.get("author")), r.get("state"), r.get("submittedAt"), repr((r.get("body") or "")[:500]))
            for ic in nodes(r.get("comments")):
                print("      INLINE", ic.get("path"), repr((ic.get("body") or "")[:400]))
    tl = d.get("timelineItems") or d.get("timeline")
    if tl:
        for t in nodes(tl):
            ts = t.get("createdAt") or ""
            if ts >= CUT:
                print("   TIMELINE", t.get("__typename"), ts, repr(str(t)[:300]))
