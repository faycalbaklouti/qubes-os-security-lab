#!/usr/bin/env python3
import json, sys, urllib.request
def get(url):
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "curl/8"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read()), r.headers.get("X-RateLimit-Remaining")
for spec in sys.argv[1:]:
    repo, n = spec.rsplit("#", 1)
    try:
        i, rem = get("https://api.github.com/repos/%s/issues/%s" % (repo, n))
    except Exception as e:
        print(spec, "ERROR", e); continue
    print("=" * 90)
    print("%s: %s [%s] by %s created %s updated %s comments=%d labels=%s assignees=%s (remaining %s)" % (spec, i["title"], i["state"], i["user"]["login"], i["created_at"], i["updated_at"], i["comments"], [l["name"] for l in i["labels"]], [a["login"] for a in i["assignees"]], rem))
    print((i["body"] or "")[:6000])
    if i["comments"]:
        cs, rem = get("https://api.github.com/repos/%s/issues/%s/comments?per_page=100" % (repo, n))
        for c in cs:
            print("--- comment by %s at %s:" % (c["user"]["login"], c["created_at"]))
            print(c["body"][:2500])
