#!/usr/bin/env python3
import json, sys, time, urllib.request, urllib.error, urllib.parse

def get(path):
    req = urllib.request.Request("https://api.github.com" + path, headers={"Accept": "application/vnd.github+json", "User-Agent": "close-11414-lane"})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r), r.headers.get("X-RateLimit-Remaining")
    except urllib.error.HTTPError as e:
        return {"error": e.code, "body": e.read().decode()[:200]}, e.headers.get("X-RateLimit-Remaining")

out = {}
pr, rem = get("/repos/QubesOS/qubes-core-admin/pulls/985")
cm, rem = get("/repos/QubesOS/qubes-core-admin/issues/985/comments?per_page=100")
out["core-admin-985"] = {"title": pr.get("title"), "user": (pr.get("user") or {}).get("login"), "state": pr.get("state"), "merged": pr.get("merged"), "closed_at": pr.get("closed_at"),
    "comments": [{"user": c["user"]["login"], "assoc": c["author_association"], "at": c["created_at"], "url": c["html_url"], "body": c["body"][:900]} for c in cm if isinstance(c, dict) and c["user"]["login"] != "codecov[bot]"][-6:]}
q = urllib.parse.quote('repo:QubesOS/qubes-issues is:issue is:closed label:"R: self-closed" -author:faycalbaklouti')
sr, rem = get("/search/issues?q=" + q + "&sort=updated&order=desc&per_page=12")
rows = []
for it in sr.get("items", [])[:12]:
    n = it["number"]
    cs, rem = get("/repos/QubesOS/qubes-issues/issues/%d/comments?per_page=100" % n)
    author = it["user"]["login"]
    mine = [c for c in cs if isinstance(c, dict) and c["user"]["login"] == author]
    team = [c for c in cs if isinstance(c, dict) and c["author_association"] in ("MEMBER", "OWNER", "COLLABORATOR")]
    rows.append({"n": n, "title": it["title"], "author": author, "closed_at": it["closed_at"], "comments": it["comments"],
                 "last_author_comment": (mine[-1]["body"][:500] if mine else None), "last_author_comment_url": (mine[-1]["html_url"] if mine else None),
                 "last_team_comment": (team[-1]["body"][:300] if team else None)})
out["self-closed"] = rows
out["remaining"] = rem
print(json.dumps(out, indent=1))
