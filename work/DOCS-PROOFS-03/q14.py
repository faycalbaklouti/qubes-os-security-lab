import json, os
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
def nodes(x):
    return x.get("nodes", []) if isinstance(x, dict) else (x or [])
def login(a):
    return a.get("login") if isinstance(a, dict) else a
for n in ["QubesOS__qubes-core-admin-client__546", "QubesOS__qubes-core-admin-linux__254"]:
    d = json.load(open(os.path.join(S, n + ".json")))
    print("##", n, d.get("updatedAt"), [l.get("name") for l in nodes(d.get("labels"))])
    for c in nodes(d.get("comments")):
        if (c.get("createdAt") or "") >= "2026-12-14T12:00" or (c.get("updatedAt") or "") >= "2026-12-14T12:00":
            print("  COMMENT", login(c.get("author")), c.get("createdAt"), c.get("updatedAt"), repr((c.get("body") or "")[:600]))
    for r in nodes(d.get("reviews")):
        if (r.get("submittedAt") or "") >= "2026-12-14T12:00":
            print("  REVIEW", login(r.get("author")), r.get("state"), r.get("submittedAt"), repr((r.get("body") or "")[:400]))
    tl = d.get("timelineItems") or d.get("timeline")
    for t in nodes(tl):
        ts = t.get("createdAt") or ""
        if ts >= "2026-12-14T12:00":
            print("  TL", t.get("__typename"), ts, repr(str(t)[:200]))
    print("  body-updated?", d.get("lastEditedAt"), "title", d.get("title"))
