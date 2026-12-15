import os, json, sys
lane = "/srv/qubes-lab/runs/completion-20261212/COMMENTS-20261214"
cited = json.load(sys.stdin)
missing = [c for c in cited if not os.path.isfile(os.path.join(lane, c))]
print("cited files:", len(cited), "missing:", missing)
q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items"
for f in sorted(os.listdir(q)):
    if f.startswith("CT-20261214-"):
        d = json.load(open(os.path.join(q, f)))
        ok = all(os.path.isfile(p) for p in d["planned"])
        print(f, d["kind"], "planned_ok=%s" % ok, "notes_len=%d" % len(d["notes"]), "not_before=%r" % d["not_before"])
print(open(os.path.join(lane, "raw/evidence-privleap-64790b14-vs-pr12.txt")).read()[-900:])
print(sorted(os.listdir(lane)), len(os.listdir(os.path.join(lane, "raw"))), "raw files")
