import hashlib
import json
import os

R = "/srv/qubes-lab/runs/completion-20261212/"
item = json.load(open(R + "JUDGE-QUEUE/items/CLOSE-11414.json", encoding="utf-8"))
print("keys:", sorted(item))
print("id=%s lane=%s kind=%s not_before=%s" % (item["id"], item["lane"], item["kind"], item["not_before"]))
print("target:", item["target"])
print("targets:", item["targets"])
print("council:", item["council"][:120])
print("proof:", item["proof"])
ok = True
for path in item["planned"]:
    name = os.path.basename(path)
    digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
    same = digest == item["planned_sha256"][name]
    ok = ok and same
    print("planned %s: exists, sha256 %s" % (path, "matches" if same else "DIFFERS"))
page = hashlib.sha256(open(R + "CLOSE-11414/page-after-edit.md", "rb").read()).hexdigest()
print("page-after-edit.md sha256", "matches" if page == item["planned_sha256"]["page-after-edit.md"] else "DIFFERS")
print("notes: %d characters, starts: %s" % (len(item["notes"]), item["notes"][:90]))
print("ALL OK" if ok and page == item["planned_sha256"]["page-after-edit.md"] else "NOT OK")
