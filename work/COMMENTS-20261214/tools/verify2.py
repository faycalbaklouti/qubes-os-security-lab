import os, json, sys
lane = "/srv/qubes-lab/runs/completion-20261212/COMMENTS-20261214"
cited = json.load(sys.stdin)
print("cited:", len(cited), "missing:", [c for c in cited if not os.path.isfile(os.path.join(lane, c))])
q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items"
for f in sorted(os.listdir(q)):
    if f.startswith("CT-20261214-"):
        d = json.load(open(os.path.join(q, f)))
        print(f, d["kind"], "planned_ok=%s" % all(os.path.isfile(p) for p in d["planned"]), "dupcheck=%s" % ("Duplicate check (14 Dec" in d["notes"]), "recheck=%s" % ("run the same check again" in d["notes"]))
for b in ("10558-pr-brief.md", "11050-test-brief.md"):
    t = open(os.path.join(lane, "planned", b)).read()
    print(b, "dup-step=%s" % ("No duplicate submissions (user rule, 14 Dec)" in t))
