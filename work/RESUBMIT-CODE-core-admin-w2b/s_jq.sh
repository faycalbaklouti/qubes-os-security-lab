#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
echo "== ours anywhere"; ls -la items claimed done held 2>/dev/null | grep -i 'core-admin-w2b'
for f in held/RESUBMIT-CODE-core-admin-w2b-1018.md items/RESUBMIT-CODE-core-admin-w2b-1018.json held/RESUBMIT-CODE-core-admin-w2b-1018.json; do [ -e "$f" ] && { echo "=== $f"; cat "$f"; echo; }; done
echo "== sibling resubmit items (names, kinds)"
for d in items held done; do for f in $d/RESUBMIT-CODE-*.json; do [ -e "$f" ] && echo "$d $(basename $f) kind=$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("kind"), "| target", d.get("target"), "| not_before", d.get("not_before"))' $f)"; done; done 2>/dev/null | head -60
echo "== items mentioning our five PRs"
grep -l -E 'qubes-core-admin(/pull/|#)(1014|1015|1016|1017|1018)([^0-9]|$)' items/* held/* done/* 2>/dev/null | head -30
ls -d claimed/* 2>/dev/null | grep -i -E '101[4-8]|SEC-KIND' | head
