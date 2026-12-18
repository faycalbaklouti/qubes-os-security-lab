import json, os, re, sys

os.chdir("/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT")
idx = json.load(open("INDEX.json"))
keys = sys.argv[1:]


def nodes(x):
    if isinstance(x, dict):
        return x.get("nodes") or x.get("edges") or []
    return x or []


for it in idx["items"]:
    u = it["url"]
    if not any(k in u for k in keys):
        continue
    d = json.load(open(it["file"]))
    texts = [("body", d.get("body") or "")]
    for c in nodes(d.get("comments")):
        c = c.get("node", c)
        texts.append(("comment " + (c.get("author") or {}).get("login", "?") + " " + c.get("createdAt", ""), c.get("body") or ""))
    print("==", u, "|", d.get("title"))
    for where, t in texts:
        links = sorted(set(re.findall(r"qubes-os-security-lab/(?:blob|tree|raw)/([0-9a-f]{7,40}|main)/(proofs/[^\s)\]>\"#]+)", t)))
        for sha, p in links:
            print("   ", where, sha[:12], p)
    commits = nodes(d.get("commits"))
    if commits:
        last = commits[-1].get("node", commits[-1])
        c = last.get("commit", last)
        print("    last commit:", (c.get("oid") or "")[:12], (c.get("messageHeadline") or "")[:80], c.get("committedDate", ""))
