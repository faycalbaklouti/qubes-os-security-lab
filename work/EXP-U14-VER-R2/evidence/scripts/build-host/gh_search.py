import json
import sys
import time
import urllib.parse
import urllib.request

OUT = "/srv/lanes/EXP-U14-VER-R2/work/gh/search.jsonl"


def search(q):
    url = "https://api.github.com/search/issues?per_page=50&q=" + urllib.parse.quote(q)
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "exp-u14-ver-r2"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        return json.load(resp), resp.headers.get("X-RateLimit-Remaining")


with open(OUT, "a") as out:
    for q in sys.argv[1:]:
        try:
            data, remaining = search(q)
        except Exception as e:
            print("ERROR", q, e)
            time.sleep(8)
            continue
        items = [
            {
                "number": i["number"],
                "repo": i["repository_url"].rsplit("/", 1)[-1],
                "state": i["state"],
                "pr": "pull_request" in i,
                "title": i["title"],
                "user": i["user"]["login"],
                "created": i["created_at"][:10],
                "url": i["html_url"],
            }
            for i in data["items"]
        ]
        out.write(json.dumps({"q": q, "total": data["total_count"], "items": items}) + "\n")
        print(f"## {q}  total={data['total_count']} remaining={remaining}")
        for i in items[:25]:
            kind = "PR" if i["pr"] else "IS"
            print(f"  {kind} {i['repo']}#{i['number']} {i['state']} {i['created']} {i['user']}: {i['title']}")
        time.sleep(7)
