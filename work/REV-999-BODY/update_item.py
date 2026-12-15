#!/usr/bin/env python3
"""Add this lane's keys to JUDGE-QUEUE/items/REV-999-DEDUP.json on the lab host (run there).

usage: update_item.py LAST_ROUND
Reads the item fresh, adds only the keys below (no other key changes), writes a temp file and renames it,
then reads it back. REV-999-PROOF adds "proof_author_lane" to the same file, so nothing else is rewritten.
"""
import json
import os
import sys

R = "/srv/qubes-lab/runs/completion-20261212"
ITEM = f"{R}/JUDGE-QUEUE/items/REV-999-DEDUP.json"
LANE = f"{R}/REV-999-BODY"
BUNDLE = f"{R}/REV-999-DEDUP/planned/qubes-core-admin-999-rev.bundle"
last_round = int(sys.argv[1])

with open(ITEM, encoding="utf-8") as f:
    before = json.load(f)

added = {
    "body_file": f"{LANE}/body.md",
    "reply_file": f"{LANE}/reply.txt",
    "title_file": f"{LANE}/title.txt",
    "body_council": f"{R}/COUNCIL/REV-999-BODY/round-{last_round}/",
    "model_line_sources": [
        f"{R}/RESUBMIT-ATTRIB/attribution.json",
        f"{R}/REV-999-DEDUP/SUMMARY.md",
        f"{R}/COUNCIL/REV-999-SHAPE/",
        f"{R}/COUNCIL/REV-999-BODY/",
        f"{LANE}/SUMMARY.md",
    ],
    "branch": "fix/firewall-expire-reload",
    "base": "main",
    "head_commit": "b9dea620aa5313c03e1ee24a959e08c4feabbf35",
    "tree_hash": "66e8a93b8dc23cb6823d4fa5112b6f765243a8ed",
}
clash = {k: (before[k], v) for k, v in added.items() if k in before and before[k] != v}
assert not clash, f"keys already set to other values: {clash}"
assert before.get("commit") == added["head_commit"] and before.get("tree") == added["tree_hash"], "item moved"
assert before.get("not_before", "") == "", before.get("not_before")

after = dict(before)
after.update(added)
if BUNDLE not in after["planned"]:
    after["planned"] = after["planned"] + [BUNDLE]
for path in [added["body_file"], added["reply_file"], added["title_file"], BUNDLE]:
    assert os.path.isfile(path), path

tmp = f"{os.path.dirname(ITEM)}/.REV-999-DEDUP.json.tmp-body"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(after, f, indent=1, ensure_ascii=False)
    f.write("\n")
os.rename(tmp, ITEM)

with open(ITEM, encoding="utf-8") as f:
    check = json.load(f)
lost = [k for k in before if k not in check]
changed = [k for k in before if k in check and check[k] != before[k] and k != "planned"]
assert not lost and not changed, (lost, changed)
assert all(check[k] == v for k, v in added.items())
assert sum(p.endswith(".bundle") for p in check["planned"]) == 1
print("item updated; keys now:", ", ".join(check))
print("proof_author_lane present:", "proof_author_lane" in check)
