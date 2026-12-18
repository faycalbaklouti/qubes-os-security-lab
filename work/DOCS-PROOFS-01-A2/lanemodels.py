
import json, re, os
d = json.load(open("/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution-v1.json"))
want = ["L4-wg2","L5b","EXP-U8-sub","EXP-U15-ver","EXP-U25-ver","I3-e2e","EXP-U9-ver","EXP-U13-ver","EXP-U12-ver","K4-final","QUBSD-14","B2F","L8-e2e-build-boot","P-fix-prs","L1c"]
lanes = {}
for x in d["attribution"]:
    for step, lst in x.get("steps", {}).items():
        for e in (lst if isinstance(lst, list) else [lst]):
            if not isinstance(e, dict): continue
            lname = str(e.get("session_or_lane")).split(" [")[0]
            for w in want:
                if lname == w or lname.startswith(w + " "):
                    lanes.setdefault(w, set()).add((e.get("model"), e.get("share"), x["item"], step))
for w in want:
    print("==", w)
    for t in sorted(lanes.get(w, []), key=str)[:8]:
        print("    ", t)
for w in want:
    p = "/srv/qubes-lab/runs/completion-20261212/" + w
    for f in ("family.note", "lane.conf", "MODEL", "model.txt"):
        if os.path.exists(os.path.join(p, f)):
            print("FILE", w, f, open(os.path.join(p, f)).read()[:300].replace("\n", " | "))
    s = os.path.join(p, "SUMMARY.md")
    if os.path.exists(s):
        for ln in open(s, errors="replace"):
            if re.search(r"(?i)model|opus|fable|gemini|gpt", ln):
                print("SUM", w, ln.strip()[:220]); 
