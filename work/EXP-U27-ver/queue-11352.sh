#!/bin/bash
# EXP-U27-ver: add the judge-queue item EXP-U27-11352-link (planned reply on qubes-issues#11352); does not post anything
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; J=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE; ID=EXP-U27-11352-link
for d in items claimed done held; do ls $J/$d 2>/dev/null | grep -q "^$ID" && { echo "$ID already exists in $d/: not overwriting"; ls -la $J/$d | grep "$ID"; exit 1; }; done
python3 - $V/manifests/$ID.json <<'PY' || exit 1
import json, os, sys
d = json.load(open(sys.argv[1]))
assert set(d) == {"id", "lane", "kind", "target", "planned", "proof", "not_before", "notes"}, sorted(d)
assert d["id"] == "EXP-U27-11352-link" and d["kind"] == "comment" and d["target"] == "QubesOS/qubes-issues#11352"
missing = [p for p in d["planned"] if not os.path.exists(p)]
assert not missing, missing
text = open(d["planned"][0]).read()
assert text.rstrip().endswith("Written with AI assistance."), "disclosure line"
body = text.rsplit("Written with AI assistance.", 1)[0].strip()
import re
n = len(re.findall(r"[.!?](?:\s|$)", re.sub(r"\(https?://[^)]*\)", "", body)))
print("reply: %d characters, %d sentences before the disclosure line; planned files present: %d" % (len(text), n, len(d["planned"])))
assert 2 <= n <= 4, n
PY
cp $V/manifests/$ID.json $J/items/$ID.json
ls -la $J/items | grep -i u27 | cut -c1-120
echo "== $(date -u +%FT%TZ) queued, nothing posted"
