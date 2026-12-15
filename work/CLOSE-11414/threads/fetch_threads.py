#!/usr/bin/env python3
import json, os, sys, time, urllib.request, urllib.error

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
API = "https://api.github.com"
TARGETS = {
    "issue-11414": "/repos/QubesOS/qubes-issues/issues/11414",
    "issue-11414-comments": "/repos/QubesOS/qubes-issues/issues/11414/comments?per_page=100",
    "issue-11414-timeline": "/repos/QubesOS/qubes-issues/issues/11414/timeline?per_page=100",
    "pr-1033": "/repos/QubesOS/qubes-core-admin/pulls/1033",
    "pr-1033-comments": "/repos/QubesOS/qubes-core-admin/issues/1033/comments?per_page=100",
    "pr-1033-reviews": "/repos/QubesOS/qubes-core-admin/pulls/1033/reviews?per_page=100",
    "pr-1033-review-comments": "/repos/QubesOS/qubes-core-admin/pulls/1033/comments?per_page=100",
    "pr-1033-timeline": "/repos/QubesOS/qubes-core-admin/issues/1033/timeline?per_page=100",
}
meta = {"fetched_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "status": {}}
for name, path in TARGETS.items():
    req = urllib.request.Request(API + path, headers={
        "Accept": "application/vnd.github+json", "User-Agent": "close-11414-lane", "X-GitHub-Api-Version": "2022-11-28"})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            body = r.read()
            meta["status"][name] = {"http": r.status, "remaining": r.headers.get("X-RateLimit-Remaining"),
                                    "link": r.headers.get("Link")}
    except urllib.error.HTTPError as e:
        body = e.read()
        meta["status"][name] = {"http": e.code, "remaining": e.headers.get("X-RateLimit-Remaining")}
    with open(os.path.join(OUT, name + ".json"), "wb") as f:
        f.write(body)
json.dump(meta, open(os.path.join(OUT, "fetch-meta.json"), "w"), indent=1)
print(json.dumps(meta, indent=1))
