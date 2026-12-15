#!/usr/bin/env python3
import json, sys, urllib.request
def get(url):
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "curl/8"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read()), r.headers.get("X-RateLimit-Remaining")
B = "https://api.github.com/repos/QubesOS/qubes-core-admin"
for spec in sys.argv[1:]:
    n, sha = spec.split(":")
    st, rem = get("%s/commits/%s/status" % (B, sha))
    print("== PR %s %s combined=%s (remaining %s)" % (n, sha[:12], st["state"], rem))
    for s in st["statuses"]:
        print("   status %-40s %-8s %s | %s | %s" % (s["context"], s["state"], s["updated_at"], (s.get("description") or "")[:70], s.get("target_url")))
    cr, rem = get("%s/commits/%s/check-runs?per_page=100" % (B, sha))
    for c in cr["check_runs"]:
        print("   check  %-40s %-10s %-10s %s | %s" % (c["name"], c["status"], c["conclusion"], c["completed_at"], c.get("html_url")))
