#!/usr/bin/env python3
import json, os, sys, time, urllib.parse, urllib.request
V = "/srv/qubes-lab/runs/completion-20261212/EXP-U15-ver"
out = os.path.join(V, "duplicates"); os.makedirs(out, exist_ok=True)
Q = {
 "01": ["firewall_lockdown", "lockdown atomic nftables", "enable-firewall leak restart", "whonix-firewall restart clearnet leak"],
 "02": ["su-l pam", "pam su-l wheel", "su -l pam_exec security-misc", "permission-lockdown su-l"],
 "03": ["curl.anondist", "uwt curl proxy wrapper", "uwtwrapper curl --proxy", "curl stream isolation wrapper proxy option"],
 "04": ["fm-shim", "fm_shim newline", "file manager shim unsafe filename", "open-with dialog newline filename"],
 "05": ["remount-secure unbound variable", "remountsecure", "remount-secure --check", "remount-secure level"],
}
hosts = ["forums.whonix.org", "forums.kicksecure.com"]
rows = []
for fid, qs in Q.items():
    for h in hosts:
        for q in qs:
            url = "https://%s/search.json?q=%s" % (h, urllib.parse.quote(q))
            try:
                req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/json"})
                d = json.load(urllib.request.urlopen(req, timeout=40))
            except Exception as e:
                rows.append((fid, h, q, "ERROR %s" % e, "", "")); time.sleep(2); continue
            json.dump(d, open(os.path.join(out, "search-%s-%s-%s.json" % (fid, h.split(".")[1], q.replace(" ", "_").replace("/", "_"))), "w"))
            topics = {t["id"]: t for t in d.get("topics", [])}
            posts = d.get("posts", [])
            if not posts:
                rows.append((fid, h, q, "no hits", "", ""))
            for p in posts[:6]:
                t = topics.get(p.get("topic_id"), {})
                rows.append((fid, h, q, "t%s/%s %s" % (p.get("topic_id"), p.get("post_number"), (p.get("created_at") or "")[:10]), (t.get("title") or "")[:90], (p.get("blurb") or "").replace("\n", " ")[:150]))
            time.sleep(1.5)
with open(os.path.join(out, "forum-search.tsv"), "w") as f:
    for r in rows:
        f.write("\t".join(r) + "\n")
seen = set()
for r in rows:
    k = (r[0], r[1], r[3])
    if k in seen: continue
    seen.add(k)
    print(" | ".join(r)[:330])
