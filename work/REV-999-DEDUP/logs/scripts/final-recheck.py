
import json, urllib.request, time, os, subprocess
out = "/srv/qubes-lab/runs/completion-20261212/REV-999-DEDUP/gh"
os.makedirs(out, exist_ok=True)
def get(name, url):
    req = urllib.request.Request(url, headers={"User-Agent": "curl", "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=60) as r:
        data = r.read()
    open(os.path.join(out, name), "wb").write(data)
    return json.loads(data)
print("checked at", time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
p = get("final-pr999.json", "https://api.github.com/repos/QubesOS/qubes-core-admin/pulls/999")
print("PR 999:", p["state"], "head", p["head"]["sha"], "base", p["base"]["sha"][:10], "updated", p["updated_at"], "comments", p["comments"], "review_comments", p["review_comments"], "commits", p["commits"], "mergeable_state", p.get("mergeable_state"), "title:", p["title"])
c = get("final-pr999.issue_comments.json", "https://api.github.com/repos/QubesOS/qubes-core-admin/issues/999/comments?per_page=100")
print("issue comments:", [(x["user"]["login"], x["created_at"]) for x in c])
r = get("final-pr999.reviews.json", "https://api.github.com/repos/QubesOS/qubes-core-admin/pulls/999/reviews?per_page=100")
print("reviews:", [(x["user"]["login"], x["state"], x["submitted_at"]) for x in r])
rc = get("final-pr999.review_comments.json", "https://api.github.com/repos/QubesOS/qubes-core-admin/pulls/999/comments?per_page=100")
print("review comments:", [(x["user"]["login"], x["created_at"]) for x in rc])
p2 = get("final-pr1036.json", "https://api.github.com/repos/QubesOS/qubes-core-admin/pulls/1036")
print("PR 1036:", p2["state"], "head", p2["head"]["sha"], "updated", p2["updated_at"], "comments", p2["comments"], "review_comments", p2["review_comments"])
b = get("final-main.json", "https://api.github.com/repos/QubesOS/qubes-core-admin/branches/main")
print("upstream main:", b["commit"]["sha"], b["commit"]["commit"]["committer"]["date"])
s = get("final-search-open-prs.json", "https://api.github.com/search/issues?per_page=50&q=repo:QubesOS/qubes-core-admin+is:pr+is:open+firewall+expire")
print("open PRs matching 'firewall expire':", [(i["number"], i["user"]["login"], i["title"][:60]) for i in s["items"]])
q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
for d in ("items", "claimed", "done", "held"):
    hits = [f for f in os.listdir(os.path.join(q, d)) if "999" in f]
    print("queue", d, "names with 999:", hits)
print(subprocess.run("grep -n 'core-admin#999\\|core-admin/pull/999' /srv/qubes-lab/tracker/docs/submissions.md | head -3; grep -rlE 'core-admin#999|core-admin/pull/999' " + q + "/items " + q + "/claimed " + q + "/held " + q + "/done 2>/dev/null | head", shell=True, capture_output=True, text=True).stdout)
