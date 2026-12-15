import json
import os

QUEUE = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
RUNS = os.path.dirname(QUEUE)


def lane_done(lane):
    try:
        with open(f"{RUNS}/{lane}/STATUS") as fh:
            return fh.readline().strip().lower().startswith("done")
    except OSError:
        return False


taken = set(os.listdir(f"{QUEUE}/claimed"))
taken |= {f.rsplit(".", 1)[0] for f in os.listdir(f"{QUEUE}/done") + os.listdir(f"{QUEUE}/held")}
for name in sorted(os.listdir(f"{QUEUE}/items")):
    if not name.endswith(".json") or name[:-5] in taken:
        continue
    item = json.load(open(f"{QUEUE}/items/{name}"))
    from_rework = str(item.get("lane", "")).startswith("RESUBMIT-CODE-") or name.startswith(("RESUBMIT-CODE-", "RESUBMIT-w2", "RCW2"))
    needs_body = from_rework and not item.get("body_file")
    lane = item.get("lane")
    if item.get("kind") != "mail" and not needs_body and (not lane or lane_done(lane)):
        print(name[:-5])
