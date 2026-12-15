#!/usr/bin/env python3
import json, urllib.request
def get(url):
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "curl/8"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read()), r.headers.get("X-RateLimit-Remaining")
pr, rem = get("https://api.github.com/repos/QubesOS/qubes-core-admin/pulls/881")
print("PR 881:", pr["title"], "| by", pr["user"]["login"], "| state", pr["state"], "merged", pr["merged"], pr["merged_at"], "| remaining", rem)
for page in (1, 2, 3):
    cs, rem = get("https://api.github.com/repos/QubesOS/qubes-core-admin/pulls/881/comments?per_page=100&page=%d" % page)
    for c in cs:
        if "empty" in c["body"].lower() or "wants_payload" in c["body"]:
            print("---", c["user"]["login"], c["created_at"], c["path"], c["html_url"])
            print(c["body"][:900])
    if len(cs) < 100:
        break
print("remaining", rem)
