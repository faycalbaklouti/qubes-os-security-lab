#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
T=/srv/qubes-lab/tracker
echo "=== dupcheck $(date -u +%FT%TZ) host=$(hostname) ==="
echo "--- core-admin include files (origin/main) ---"
cd /srv/qubes-lab/repos/qubes-core-admin
for f in admin-global-rwx admin-global-ro admin-local-rwx admin-local-ro; do echo "## $f"; git show origin/main:qubes-rpc-policy/$f; done
echo "--- tracker submissions.md matches ---"
grep -n -i -E "admin-global|template-gui|gui domain|gui-domain|sys-gui|guivm|GUI domains" $T/docs/submissions.md | cut -c1-400
echo "--- tracker grep (advisories, proofs, docs, held) for admin-global-rwx / admin-global-permissions ---"
cd $T && git log -1 --format='%h %ad' --date=iso
grep -rl -E "admin-global-rwx|admin-global-permissions" --include=*.md --include=*.json --include=*.patch . 2>/dev/null | grep -v "^./ops/" | head -40
echo "--- JUDGE-QUEUE items/claimed/done/held mentioning admin-global or template-gui ---"
cd $R/JUDGE-QUEUE && grep -l -i -E "admin-global|template-gui" items/* held/* done/* 2>/dev/null; ls claimed | grep -i -E "U51"
echo "--- RESUBMIT ACTIONS.md matches ---"
grep -n -i -E "admin-global|template-gui|gui-domain|sys-gui|salt-dom0-virtual" $R/RESUBMIT-20261214/ACTIONS.md | cut -c1-400 | head -40
echo "--- ledger dup-search files ---"
ls -la $R/ledger 2>/dev/null | head; find $R -maxdepth 2 -name 'dup-search-EXP-U51-01*' 2>/dev/null | head
echo "--- GITHUB-SNAPSHOT index taken_at + matches ---"
python3 - <<'PY'
import json
p="/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/INDEX.json"
d=json.load(open(p))
print("taken_at", d.get("taken_at"), "keys", list(d.keys())[:8])
items=d.get("items") or d.get("entries") or []
print("n items", len(items))
import re
for it in items:
    s=json.dumps(it)
    if re.search(r"salt-dom0-virtual|gui domain|gui-domain|sys-gui|admin-global|GUI domains|guivm", s, re.I):
        print(it.get("url"), "|", it.get("type"), "|", it.get("title"), "|", it.get("updatedAt"), "|", it.get("file"))
PY
