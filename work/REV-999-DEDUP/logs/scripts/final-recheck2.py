
import json, urllib.request, time, os, subprocess
out = "/srv/qubes-lab/runs/completion-20261212/REV-999-DEDUP/gh"
print("checked at", time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
print(subprocess.run("git ls-remote https://github.com/QubesOS/qubes-core-admin refs/heads/main refs/heads/release4.3 refs/pull/999/head refs/pull/1036/head", shell=True, capture_output=True, text=True, timeout=90).stdout)
try:
    req = urllib.request.Request("https://api.github.com/search/issues?per_page=50&q=repo:QubesOS/qubes-core-admin+is:pr+is:open+firewall+expire", headers={"User-Agent": "curl"})
    data = urllib.request.urlopen(req, timeout=60).read()
    open(os.path.join(out, "final-search-open-prs.json"), "wb").write(data)
    print("open PRs matching 'firewall expire':")
    for i in json.loads(data)["items"]:
        print("  ", i["number"], i["user"]["login"], i["updated_at"], i["title"][:70])
except Exception as e:
    print("search failed:", e)
q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
for d in ("items", "claimed", "done", "held"):
    print("queue", d, "names with 999:", [f for f in os.listdir(os.path.join(q, d)) if "999" in f])
print(subprocess.run("grep -n 'core-admin#999\\|core-admin/pull/999' /srv/qubes-lab/tracker/docs/submissions.md | head -3; echo '--- queue files mentioning #999:'; grep -rlE 'core-admin#999|core-admin/pull/999' " + q + "/items " + q + "/claimed " + q + "/held " + q + "/done 2>/dev/null | head", shell=True, capture_output=True, text=True).stdout)
