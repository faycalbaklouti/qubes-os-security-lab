
import json, urllib.request
UA = "upstream-status-check/1.0"
def get(u):
    return json.loads(urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": UA}), timeout=60).read().decode())
B = "https://codeberg.org/api/v1/repos/tasket/wyng-backup"
out = {}
for k, u in (("issue", B + "/issues/311"), ("comments", B + "/issues/311/comments"), ("commits", B + "/commits?limit=20&stat=false&verification=false&files=false"), ("tags", B + "/tags?limit=5"), ("releases", B + "/releases?limit=5")):
    try:
        d = get(u)
    except Exception as e:
        out[k] = {"error": str(e)[:120]}; continue
    if k == "issue":
        out[k] = {"state": d["state"], "title": d["title"], "created": d["created_at"], "updated": d["updated_at"], "closed": d.get("closed_at"), "labels": [l["name"] for l in d.get("labels", [])], "body": d["body"][:900]}
    elif k == "comments":
        out[k] = [(c["user"]["login"], c["created_at"], c["body"][:400]) for c in d]
    elif k == "commits":
        out[k] = [(c["sha"][:10], c["commit"]["committer"]["date"][:16], c["commit"]["message"].split("\n")[0][:110]) for c in d]
    elif k == "tags":
        out[k] = [(t["name"], t["commit"]["created"][:16] if t.get("commit") else "") for t in d]
    else:
        out[k] = [(r["tag_name"], r["published_at"][:16]) for r in d]
print(json.dumps(out))
