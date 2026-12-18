import json, os, sys

os.chdir("/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT")
idx = json.load(open("INDEX.json"))
keys = sys.argv[1:]


def nodes(x):
    if isinstance(x, dict):
        return x.get("nodes") or x.get("edges") or []
    return x or []


for it in idx["items"]:
    u = it["url"]
    if not any(k in u for k in keys):
        continue
    d = json.load(open(it["file"]))
    cs = [c.get("node", c) for c in nodes(d.get("comments"))]
    rs = [r.get("node", r) for r in nodes(d.get("reviews"))]
    print(u, "|", d.get("state"), "| draft:", d.get("isDraft"), "| upd:", d.get("updatedAt"),
          "| head:", (d.get("headRefOid") or "")[:12], "| comments:", len(cs), "| reviews:", len(rs))
    for c in cs:
        a = (c.get("author") or {}).get("login", "?")
        if a == "faycalbaklouti":
            continue
        print("    C", a, c.get("createdAt", ""), (c.get("body") or "")[:400].replace("\n", " "))
    for r in rs:
        a = (r.get("author") or {}).get("login", "?")
        if a == "faycalbaklouti":
            continue
        print("    R", a, r.get("state"), r.get("submittedAt", r.get("createdAt", "")),
              (r.get("body") or "")[:300].replace("\n", " "))
