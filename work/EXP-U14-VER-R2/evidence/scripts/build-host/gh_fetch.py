import json
import sys
import time
import urllib.request

OUT = "/srv/lanes/EXP-U14-VER-R2/work/gh"
API = "https://api.github.com"


def get(path):
    req = urllib.request.Request(API + path, headers={"Accept": "application/vnd.github+json", "User-Agent": "exp-u14-ver-r2"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        remaining = resp.headers.get("X-RateLimit-Remaining")
        return json.load(resp), remaining


def save(name, path):
    data, remaining = get(path)
    with open(f"{OUT}/{name}.json", "w") as f:
        json.dump(data, f, indent=1)
    print(name, "ok", "remaining", remaining, file=sys.stderr)
    return data


jobs = [a.split("=", 1) for a in sys.argv[1:]]
for name, path in jobs:
    try:
        save(name, path)
    except Exception as e:
        print(name, "ERROR", e, file=sys.stderr)
    if path.startswith("/search/"):
        time.sleep(7)
