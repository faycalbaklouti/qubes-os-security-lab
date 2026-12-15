#!/usr/bin/python3
import json, sys, time, urllib.request
out_dir = sys.argv[1]
for i, ref in enumerate(sys.argv[2:]):
    if i:
        time.sleep(2)
    repo, num = ref.split("#")
    def get(url):
        req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "u58-ver-dup-check"})
        return json.load(urllib.request.urlopen(req, timeout=30))
    it = get(f"https://api.github.com/repos/{repo}/issues/{num}")
    com = get(f"https://api.github.com/repos/{repo}/issues/{num}/comments?per_page=50")
    json.dump({"issue": it, "comments": com}, open(f"{out_dir}/{repo.replace('/', '__')}__{num}.json", "w"), indent=1)
    print(f"===== {ref} [{it['state']}] {it['title']} (by {it['user']['login']}, {it['created_at']})")
    print((it.get("body") or "")[:2500])
    for c in com:
        print(f"--- comment {c['user']['login']} {c['created_at']}:")
        print((c.get("body") or "")[:1200])
