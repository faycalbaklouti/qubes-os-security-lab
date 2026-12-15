
import json, os, sys, time, urllib.request
BASE = "https://api.github.com/repos/QubesOS/qubes-core-admin"
OUT = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2c"
def get(url):
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "curl/8"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read(), r.headers.get("X-RateLimit-Remaining")
for n in (1019, 1021, 1022, 1023, 1024):
    d = os.path.join(OUT, "PR-%d" % n, "live2")
    os.makedirs(d, exist_ok=True)
    data = {}
    for name, url in [("pr.json", "%s/pulls/%d" % (BASE, n)), ("reviews.json", "%s/pulls/%d/reviews?per_page=100" % (BASE, n)),
                      ("review-comments.json", "%s/pulls/%d/comments?per_page=100" % (BASE, n)), ("issue-comments.json", "%s/issues/%d/comments?per_page=100" % (BASE, n))]:
        try:
            body, rem = get(url)
            open(os.path.join(d, name), "wb").write(body)
            data[name] = json.loads(body)
        except Exception as e:
            print(n, name, "ERROR", e)
            data[name] = None
    pr = data.get("pr.json") or {}
    if "head" in pr:
        print("#%d: state=%s draft=%s head=%s updated=%s commits=%s +%s/-%s mergeable_state=%s" % (n, pr["state"], pr.get("draft"), pr["head"]["sha"][:8], pr["updated_at"], pr["commits"], pr["additions"], pr["deletions"], pr.get("mergeable_state")))
        print("   title=%r labels=%s" % (pr["title"], [l["name"] for l in pr.get("labels", [])]))
    for key in ("reviews.json", "review-comments.json", "issue-comments.json"):
        items = data.get(key) or []
        print("   %s: %d" % (key, len(items)))
        for c in items:
            when = c.get("submitted_at") or c.get("created_at")
            print("     %s at %s: %r" % (c["user"]["login"], when, (c.get("body") or c.get("state") or "")[:100]))
    time.sleep(0.5)
print("fetched", time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "remaining", rem)
