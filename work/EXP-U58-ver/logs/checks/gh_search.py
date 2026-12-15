#!/usr/bin/python3
import json, sys, time, urllib.parse, urllib.request
out_dir = sys.argv[1]
queries = sys.argv[2:]
for i, q in enumerate(queries):
    if i:
        time.sleep(7)
    url = "https://api.github.com/search/issues?per_page=15&q=" + urllib.parse.quote(q)
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "u58-ver-dup-check"})
    try:
        data = json.load(urllib.request.urlopen(req, timeout=30))
    except Exception as e:
        print(f"QUERY {q!r}: ERROR {e}")
        continue
    fn = out_dir + "/" + "".join(c if c.isalnum() else "_" for c in q)[:80] + ".json"
    json.dump(data, open(fn, "w"), indent=1)
    print(f"QUERY {q!r}: total={data.get('total_count')}")
    for it in data.get("items", []):
        kind = "PR" if "pull_request" in it else "issue"
        print(f"  {it['html_url']} [{kind} {it['state']}] {it['title'][:110]}")
