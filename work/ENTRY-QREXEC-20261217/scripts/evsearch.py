#!/usr/bin/env python3
import os, re, json, sys, collections
TERMS = json.loads(open(sys.argv[1]).read())
roots = ["/srv/qubes-lab/runs/completion-20261212", "/srv/qubes-lab/runs/privacy-candidate-2309d830-20261217", "/srv/qubes-lab/tracker/audit", "/srv/qubes-lab/tracker/docs", "/srv/qubes-lab/tracker/advisories", "/srv/qubes-lab/tracker/proofs", "/srv/qubes-lab/tracker/verification", "/srv/qubes-lab/tracker/evidence", "/srv/qubes-lab/tracker/work", "/srv/qubes-lab/tracker/traces"]
skipdirs = {".git", "node_modules", "repos", "worktree", "worktrees", "src", "clone", "clones", "build", "linux", "xen"}
exts = (".md", ".json", ".txt", ".log", ".jsonl", ".csv", ".tsv", ".yaml", ".yml")
SELF = "ENTRY-QREXEC-20261217"
lineref = re.compile(r"(\.(py|c|h|rs|sh)[:#]L?\d+|:\d+(-\d+)?\b|line \d+|L\d+)")
res = {k: collections.Counter() for k in TERMS}
samples = {k: collections.defaultdict(list) for k in TERMS}
nfiles = 0
for root in roots:
    for dp, dns, fns in os.walk(root):
        dns[:] = [d for d in dns if d not in skipdirs and not d.startswith(".") and SELF not in d]
        for fn in fns:
            if not fn.endswith(exts): continue
            p = os.path.join(dp, fn)
            try:
                if os.path.getsize(p) > 3_000_000: continue
                data = open(p, "r", errors="replace").read()
            except Exception: continue
            nfiles += 1
            for k, ts in TERMS.items():
                hit = [t for t in ts if t in data]
                if not hit: continue
                res[k][p] += sum(data.count(t) for t in hit)
                if len(samples[k][p]) < 3:
                    for line in data.splitlines():
                        if any(t in line for t in hit) and lineref.search(line):
                            samples[k][p].append(line.strip()[:260])
                            if len(samples[k][p]) >= 3: break
out = {"nfiles": nfiles, "rows": {}}
for k in TERMS:
    files = res[k].most_common()
    lanes = collections.Counter()
    for p, c in files:
        rel = p.replace("/srv/qubes-lab/runs/completion-20261212/", "R/").replace("/srv/qubes-lab/tracker/", "T/")
        lane = rel.split("/")[1] if rel.startswith("R/") else "/".join(rel.split("/")[:3])
        lanes[lane] += c
    out["rows"][k] = {"nfiles": len(files), "top_lanes": lanes.most_common(25),
                      "with_lineref": [(p.replace("/srv/qubes-lab/runs/completion-20261212/","R/").replace("/srv/qubes-lab/tracker/","T/"), s) for p, s in samples[k].items() if s][:40]}
json.dump(out, open(sys.argv[2], "w"), indent=1)
print("files scanned", nfiles)

