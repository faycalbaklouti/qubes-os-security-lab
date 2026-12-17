#!/usr/bin/env python3
import hashlib
import json
import os
import re

R = "/srv/qubes-lab/runs/completion-20261212"
D = R + "/EXP-U41-02-FABLE"
item = json.load(open(R + "/JUDGE-QUEUE/items/EXP-U41-02-FABLE.json"))
bad = []
for rel, want in item["planned_sha256"].items():
    got = hashlib.sha256(open(os.path.join(D, rel), "rb").read()).hexdigest()
    print("%s %s" % ("SAME" if got == want else "DIFFERENT", rel))
    bad += [] if got == want else [rel]
texts = {rel: open(os.path.join(D, rel)).read() for rel in item["planned_sha256"]}
texts["README"] = open(item["proof"] + "/README.md").read()
for rel, text in texts.items():
    for pat in (r"pseudonym", r"go only to", r"not in this mail", r"separate mail", r"only carries the scripts",
                r"41ffdc2844dc074a", r"^base-commit: 41ffdc", r"Assisted-by:.*\n.*diff --git"):
        if re.search(pat, text, re.I | re.M):
            bad.append("%s: %s" % (rel, pat))
    print("%s: <PROOF_URL> x%d, <MESSAGE-ID> x%d, 'No person has reviewed' %s" % (
        rel, text.count("<PROOF_URL>"), text.count("<MESSAGE-ID>"), "yes" if "No person has reviewed" in text else "no"))
cover = texts["series/0000-cover-letter.txt"]
assert "base-commit: 78bbcc7d51cb6e043c739bc2402188dac8ed34e1" in cover
for rel in ("series/0001-igb-remove-the-MAC-filters-of-a-VF-when-the-VF-is-re.patch",
            "series/0002-igb-do-not-move-a-MAC-filter-to-another-pool.patch"):
    notes = texts[rel].split("\n---\n", 1)[1].split("\ndiff --git", 1)[0]
    if "Assisted-by:" in notes or "No person has reviewed or tested it." not in notes:
        bad.append(rel + ": notes")
for f in item["proof_placeholder_files"]:
    assert f.endswith((".md", ".txt")) and open(f).read().count("<PROOF_URL>") == 1, f
for k in ("bundle", "bundle_tested"):
    assert hashlib.sha256(open(item[k], "rb").read()).hexdigest() == item[k + "_sha256"], k
print("STATUS exists:", os.path.exists(D + "/STATUS"))
print("FINAL-CHECK", "OK" if not bad else "PROBLEMS " + json.dumps(bad))
