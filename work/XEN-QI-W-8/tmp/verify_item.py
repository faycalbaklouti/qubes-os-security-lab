import json, hashlib
p = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XEN-QI-8-issue.json"
d = json.load(open(p))
b = open(d["body_file"], "rb").read()
print("kind", d["kind"], "| target", d["target"], "| template", d["template"], "| priority", d["priority"])
print("title", d["title"])
print("body in planned:", d["body_file"] in d["planned"], "| sha ok:", hashlib.sha256(b).hexdigest() == d["body_sha256"])
print("ends with tag:", d["title"].endswith("[bug:mid]"), "| headings:", [l for l in b.decode().splitlines() if l.startswith("### ")])
