#!/usr/bin/env python3
import os, re, json, sys, collections
RX = {k: re.compile(v) for k, v in json.loads(open(sys.argv[1]).read()).items()}
roots = ["/srv/qubes-lab/runs/completion-20261212", "/srv/qubes-lab/tracker/audit", "/srv/qubes-lab/tracker/docs", "/srv/qubes-lab/tracker/advisories", "/srv/qubes-lab/tracker/proofs", "/srv/qubes-lab/tracker/verification", "/srv/qubes-lab/tracker/evidence", "/srv/qubes-lab/tracker/traces"]
skipdirs = {".git", "node_modules", "repos", "worktree", "worktrees", "src", "clone", "clones", "build", "linux", "xen", "raw"}
noise = re.compile(r"/(COUNCIL|STYLE-[A-Z-]+|STYLE-DATA-\d+|COMMENTS-\d+|GITHUB-SNAPSHOT|JUDGE-QUEUE|WATCH[^/]*|QUALITY-SKILLS-\d+|ENTRY-QREXEC-20261217[^/]*)/")
exts = (".md", ".json", ".txt", ".log", ".csv", ".tsv", ".yaml", ".yml")
hits = {k: collections.defaultdict(list) for k in RX}
for root in roots:
    for dp, dns, fns in os.walk(root):
        dns[:] = [d for d in dns if d not in skipdirs and not d.startswith(".")]
        if noise.search(dp + "/"): 
            dns[:] = []; continue
        for fn in fns:
            if not fn.endswith(exts): continue
            p = os.path.join(dp, fn)
            try:
                if os.path.getsize(p) > 3_000_000: continue
                data = open(p, "r", errors="replace").read()
            except Exception: continue
            for k, r in RX.items():
                if not r.search(data): continue
                for line in data.splitlines():
                    if r.search(line):
                        hits[k][p].append(line.strip()[:300])
out = {}
for k in RX:
    items = sorted(hits[k].items(), key=lambda kv: -len(kv[1]))
    out[k] = [(p.replace("/srv/qubes-lab/runs/completion-20261212/","R/").replace("/srv/qubes-lab/tracker/","T/"), len(v), v[:4]) for p, v in items[:30]]
json.dump(out, open(sys.argv[2], "w"), indent=1)
print("done")

