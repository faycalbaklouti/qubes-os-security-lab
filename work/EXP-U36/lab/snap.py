import json, sys
base = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/"
def who(c):
    a = c.get("author") or c.get("user") or {}
    return a.get("login") if isinstance(a, dict) else a
def aslist(x):
    if isinstance(x, dict):
        for k in ("nodes", "items", "edges"):
            if k in x:
                return x[k]
        return list(x.values())
    return x or []
for f in sys.argv[1:]:
    d = json.load(open(base + f))
    print("=====", f, d.get("state"), "|", d.get("title"), "| updated", d.get("updatedAt"))
    print("keys:", sorted(d.keys()))
    print("labels:", d.get("labels"))
    print((d.get("body") or "")[:1800])
    for c in aslist(d.get("comments")):
        print("--- comment by", who(c), c.get("createdAt") or c.get("created_at"))
        print((c.get("body") or "")[:1500])
    for c in aslist(d.get("reviews")):
        print("--- review by", who(c), c.get("state"), c.get("submittedAt"))
        print((c.get("body") or "")[:1500])
        for ic in aslist(c.get("comments")):
            print("    inline:", ic.get("path"), ic.get("line"), "|", (ic.get("body") or "")[:900])
