import json
import os
import sys

ITEM = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-CODE-dist-upgrade-26.json"
LANE = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-PROSE-dist-upgrade"

council_round = sys.argv[1]
sources = json.load(open(os.path.join(LANE, "model_line_sources.json")))
item = json.load(open(ITEM))
item["body_file"] = os.path.join(LANE, "PR-26", "body.md")
item["body_council"] = ("/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-PROSE-dist-upgrade-26 "
                        f"(rounds 1 to {council_round}; round {council_round} RESULT: clean; plan in {LANE}/PR-26/PLAN.md)")
item["model_line_sources"] = sources
tmp = ITEM + ".tmp"
with open(tmp, "w") as fh:
    json.dump(item, fh, indent=1, ensure_ascii=False)
    fh.write("\n")
os.replace(tmp, ITEM)
print(json.dumps({k: item[k] for k in ("kind", "body_file", "body_council")}, indent=1))
