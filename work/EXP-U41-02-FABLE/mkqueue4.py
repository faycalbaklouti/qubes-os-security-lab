#!/usr/bin/env python3
# Updates JUDGE-QUEUE/items/EXP-U41-02-FABLE.json in place on the lab host for the hold fix of 17 Dec: every key of the
# update file replaces the item's key (null deletes it), and the hashes are computed from the lab-host files.
import hashlib
import json
import os
import sys

R = "/srv/qubes-lab/runs/completion-20261212"
D = R + "/EXP-U41-02-FABLE"
ITEM = R + "/JUDGE-QUEUE/items/EXP-U41-02-FABLE.json"


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


update = json.load(open(sys.argv[1]))
item = json.load(open(ITEM))
for key, value in update.items():
    if value is None:
        item.pop(key, None)
    else:
        item[key] = value
planned = [D + "/series/" + f for f in sorted(os.listdir(D + "/series"))] + [D + "/REPORT.txt"]
assert [os.path.basename(p) for p in planned] == [
    "0000-cover-letter.txt", "0001-igb-remove-the-MAC-filters-of-a-VF-when-the-VF-is-re.patch",
    "0002-igb-do-not-move-a-MAC-filter-to-another-pool.patch", "REPORT.txt"], planned
item["planned"] = planned
item["planned_sha256"] = {os.path.relpath(p, D): sha(p) for p in planned}
item["bundle_sha256"] = sha(item["bundle"])
item["bundle_tested_sha256"] = sha(item["bundle_tested"])
for f in item["proof_placeholder_files"]:
    assert open(f).read().count("<PROOF_URL>") == 1, f
for f in planned[1:3]:
    assert "PROOF_URL" not in open(f).read(), f
assert os.path.isfile(item["proof"] + "/README.md"), item["proof"]
json.dump(item, open(ITEM + ".tmp", "w"), indent=1)
os.replace(ITEM + ".tmp", ITEM)
print(ITEM)
print(json.dumps({k: item[k] for k in ("planned_sha256", "bundle_sha256", "bundle_tested_sha256", "tree", "proof")}, indent=1))
