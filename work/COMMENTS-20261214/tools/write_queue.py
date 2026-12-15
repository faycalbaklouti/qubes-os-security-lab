import json, sys, os
d = json.load(sys.stdin)
q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items"
for it in d:
    p = os.path.join(q, it["id"] + ".json")
    if os.path.exists(p):
        print("EXISTS, not overwritten:", p)
        continue
    for f in it["planned"]:
        assert os.path.isfile(f), f
    with open(p, "w") as fh:
        json.dump(it, fh, indent=1, ensure_ascii=False)
        fh.write("\n")
for it in d:
    p = os.path.join(q, it["id"] + ".json")
    json.load(open(p))
    print("OK", p, os.path.getsize(p))
