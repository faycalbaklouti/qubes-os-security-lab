#!/usr/bin/env python3
import json, os, sys, time, urllib.request
BASE = "https://api.github.com/repos/QubesOS/qubes-core-admin"
OUT = sys.argv[1]
PRS = [int(x) for x in sys.argv[2:]]
def get(url, accept="application/vnd.github+json"):
    req = urllib.request.Request(url, headers={"Accept": accept, "User-Agent": "curl/8"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read(), dict(r.headers)
for n in PRS:
    d = os.path.join(OUT, "PR-%d" % n, "live")
    os.makedirs(d, exist_ok=True)
    for name, url in [
        ("pr.json", "%s/pulls/%d" % (BASE, n)),
        ("reviews.json", "%s/pulls/%d/reviews?per_page=100" % (BASE, n)),
        ("review-comments.json", "%s/pulls/%d/comments?per_page=100" % (BASE, n)),
        ("issue-comments.json", "%s/issues/%d/comments?per_page=100" % (BASE, n)),
        ("timeline.json", "%s/issues/%d/timeline?per_page=100" % (BASE, n)),
    ]:
        try:
            body, hdr = get(url)
            open(os.path.join(d, name), "wb").write(body)
            print(n, name, len(body), "remaining", hdr.get("X-RateLimit-Remaining"))
        except Exception as e:
            print(n, name, "ERROR", e)
    for name, url in [("pr.diff", "https://github.com/QubesOS/qubes-core-admin/pull/%d.diff" % n),
                      ("pr.patch", "https://github.com/QubesOS/qubes-core-admin/pull/%d.patch" % n)]:
        try:
            body, hdr = get(url, accept="*/*")
            open(os.path.join(d, name), "wb").write(body)
            print(n, name, len(body))
        except Exception as e:
            print(n, name, "ERROR", e)
    time.sleep(1)
open(os.path.join(OUT, "live-fetched.at"), "w").write(time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()) + "\n")
