#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cd /srv/qubes-lab/tracker
P=proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md
echo "===== blame summary of the proof page (commit, author, lines)"
git blame --line-porcelain HEAD -- $P | awk '/^[0-9a-f]{40} /{c=substr($1,1,7)} /^author /{a[c]=$2" "$3} /^\t/{n[c]++} END{for(k in n) print k, n[k], a[k]}'
echo "===== d8ffeed -> a909faa shortstat for the page"; git diff --shortstat d8ffeed a909faa -- $P
echo "===== lines of the page that survive from d8ffeed"; git blame -s HEAD -- $P | grep -c '^d8ffeed' ; git blame -s HEAD -- $P | grep '^d8ffeed' | cut -c1-150 | head -40
echo "===== 'Models used:' in tracker pages"; grep -r -l "^Models used:" --include='*.md' proofs advisories docs README.md 2>/dev/null | head -20; grep -r -h "^Models used:" --include='*.md' proofs advisories docs 2>/dev/null | cut -c1-260 | head -8
echo "===== how the index row is written"; ls ops/tools | grep -i -E "publish|gate|index" ; grep -n -E "proofs/README|README.md|def |index|row" ops/tools/publish_and_push.py 2>/dev/null | cut -c1-170 | head -40
echo "===== rework lanes that mention 11414 or core-admin 1033"
for d in $R/RESUBMIT-PROSE* $R/RESUBMIT-ISSUES* $R/TIGHTEN-COMMENTS* $R/RESUBMIT-CODE-core-admin*; do [ -d "$d" ] || continue; h=$(grep -r -l -E "qubes-issues#11414|issues/11414|core-admin#1033|pull/1033" "$d" 2>/dev/null | head -5 | tr '\n' ' '); echo "$(basename $d): STATUS=$(head -c 100 $d/STATUS 2>/dev/null | tr '\n' ' ') | $h"; done
ls $R | grep -E "^RESUBMIT|^TIGHTEN" | tr '\n' ' '
echo; echo "===== queue items that target 11414 or 1033 now"
grep -l -r -E "qubes-issues/issues/11414|qubes-issues#11414|qubes-core-admin/pull/1033|qubes-core-admin#1033" $R/JUDGE-QUEUE/items $R/JUDGE-QUEUE/held 2>/dev/null
echo "===== submissions.md rows now"; grep -n -E "11414|core-admin#1033" docs/submissions.md | cut -c1-260; sed -n '3p' docs/submissions.md
