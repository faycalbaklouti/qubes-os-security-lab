
import json, re, urllib.request, urllib.parse, html
UA = "upstream-status-check/1.0"
def get(u, accept=None):
    h = {"User-Agent": UA}
    if accept: h["Accept"] = accept
    return urllib.request.urlopen(urllib.request.Request(u, headers=h), timeout=60).read().decode("utf-8", "replace")
out = {}
def safe(k, f):
    try: out[k] = f()
    except Exception as e: out[k] = {"error": str(e)[:200]}
def wyng():
    i = json.loads(get("https://codeberg.org/api/v1/repos/tasket/wyng-backup/issues/311"))
    cm = json.loads(get("https://codeberg.org/api/v1/repos/tasket/wyng-backup/issues/311/comments"))
    tl = json.loads(get("https://codeberg.org/api/v1/repos/tasket/wyng-backup/issues/311/timeline"))
    rel = json.loads(get("https://codeberg.org/api/v1/repos/tasket/wyng-backup/releases?limit=3"))
    commits = json.loads(get("https://codeberg.org/api/v1/repos/tasket/wyng-backup/commits?limit=15"))
    return {"state": i["state"], "title": i["title"], "created": i["created_at"], "updated": i["updated_at"], "closed": i.get("closed_at"), "labels": [l["name"] for l in i.get("labels", [])], "body": i["body"][:700],
            "comments": [(c["user"]["login"], c["created_at"], c["body"][:300]) for c in cm],
            "timeline": [(t.get("type"), t.get("created_at"), (t.get("ref_commit_sha") or "")[:10], (t.get("body") or "")[:120]) for t in tl][-15:],
            "releases": [(r["tag_name"], r["published_at"], r["name"]) for r in rel],
            "commits": [(c["sha"][:10], c["commit"]["committer"]["date"], c["commit"]["message"].split("\n")[0][:100]) for c in commits]}
safe("wyng", wyng)
def virgl():
    p = "virgl%2Fvirglrenderer"
    cm = json.loads(get(f"https://gitlab.freedesktop.org/api/v4/projects/{p}/repository/commits?since=2026-12-10T00:00:00Z&per_page=50"))
    cma = json.loads(get(f"https://gitlab.freedesktop.org/api/v4/projects/{p}/repository/commits?since=2026-12-01T00:00:00Z&per_page=50&path=src/drm/amdgpu"))
    mrs = json.loads(get(f"https://gitlab.freedesktop.org/api/v4/projects/{p}/merge_requests?updated_after=2026-12-14T00:00:00Z&per_page=50&state=all"))
    arch = get("https://lists.freedesktop.org/archives/virglrenderer-devel/")
    months = re.findall(r'href="(\d{4}-\w+)/(?:thread|date)\.html"', arch)[:3]
    return {"commits_since_1210": [(c["short_id"], c["committed_date"][:16], c["author_name"], c["title"][:90]) for c in cm],
            "amdgpu_commits_since_1201": [(c["short_id"], c["committed_date"][:16], c["author_name"], c["title"][:90]) for c in cma],
            "mrs": [(m["iid"], m["state"], m["updated_at"][:16], m["author"]["username"], m["title"][:90]) for m in mrs],
            "archive_months": months}
safe("virgl", virgl)
def forum():
    t = json.loads(get("https://forum.qubes-os.org/t/35168.json"))
    first = (t.get("post_stream", {}).get("posts") or [{}])[0]
    return {"title": t.get("title"), "posts_count": t.get("posts_count"), "last_posted_at": t.get("last_posted_at"), "created_at": t.get("created_at"), "first_post_updated": first.get("updated_at"), "first_post_version": first.get("version"), "closed": t.get("closed"), "archived": t.get("archived")}
safe("forum", forum)
def winpv():
    res = {}
    page = get("https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/threads.html")
    for pat in (r"\[PATCH v2 00/26\] General reliability fixes for XenVif", r"\[PATCH v2 08/26\]", r"\[PATCH 00/25\] General reliability fixes for XenVif", r"xenvbd: raising sector-size"):
        m = re.search(r'<a name="(\d+)" href="([^"]+)">\s*' + pat, page)
        if not m: res[pat] = None; continue
        url = "https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/" + m.group(2)
        msg = get(url)
        d = re.search(r"<li>\s*<em>Date</em>:\s*([^<]+)", msg)
        res[pat] = {"url": url, "date": d.group(1).strip() if d else None}
    return res
safe("winpv", winpv)
print(json.dumps(out))
