import datetime
import json
import os

QUEUE = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
now = datetime.datetime.now(datetime.timezone.utc)
taken = set(os.listdir(f"{QUEUE}/claimed"))
taken |= {f.rsplit(".", 1)[0] for f in os.listdir(f"{QUEUE}/done") + os.listdir(f"{QUEUE}/held")}
for name in sorted(os.listdir(f"{QUEUE}/items")):
    if not name.endswith(".json") or name[:-5] in taken:
        continue
    item = json.load(open(f"{QUEUE}/items/{name}"))
    not_before = item.get("not_before") or ""
    due = not not_before or datetime.datetime.fromisoformat(not_before.replace("Z", "+00:00")) <= now
    from_rework = str(item.get("lane", "")).startswith("RESUBMIT-CODE-") or name.startswith(("RESUBMIT-CODE-", "RESUBMIT-w2", "RCW2"))
    needs_body = from_rework and not item.get("body_file")
    if due and item.get("kind") != "mail" and not needs_body:
        print(name[:-5])
