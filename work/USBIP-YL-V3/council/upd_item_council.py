import json, os, sys
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
p = f"{Q}/items/USBIP-YL-reply.json"
assert not os.path.exists(f"{Q}/claimed/USBIP-YL-reply"), "claimed meanwhile"
d = json.load(open(p))
line = sys.argv[1]
notes = d["notes"]
if notes.startswith("COUNCIL"):
    notes = notes.split(" || ", 1)[1]
d["notes"] = line + " || " + notes
tmp = p + ".tmp"
json.dump(d, open(tmp, "w"), indent=1)
os.replace(tmp, p)
print(d["notes"][:700])
