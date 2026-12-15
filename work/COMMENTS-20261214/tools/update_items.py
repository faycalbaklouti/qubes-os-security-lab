import json, sys, os
d = json.load(sys.stdin)
q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
lane = "/srv/qubes-lab/runs/completion-20261212/COMMENTS-20261214"
for iid, it in d["items"].items():
    if os.path.exists(os.path.join(q, "claimed", iid)):
        print("CLAIMED, not touched:", iid); continue
    p = os.path.join(q, "items", iid + ".json")
    tmp = p + ".tmp"
    with open(tmp, "w") as fh:
        json.dump(it, fh, indent=1, ensure_ascii=False); fh.write("\n")
    os.replace(tmp, p)
    json.load(open(p)); print("updated", iid, os.path.getsize(p))
for name, txt in d["briefs"].items():
    with open(os.path.join(lane, "planned", name), "w") as fh: fh.write(txt)
    print("brief", name, len(txt))
