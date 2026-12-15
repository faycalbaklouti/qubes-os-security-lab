cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items
for f in RESUBMIT-CODE-core-admin-w2b-1018.json RESUBMIT-CODE-doc-1788.json REV-999-DEDUP.json; do echo "#### $f"; cat $f; echo; done
ls | grep -c RESUBMIT-CODE
ls | grep RESUBMIT-CODE
P=$(python3 -c "import json;d=json.load(open('RESUBMIT-CODE-core-admin-w2b-1018.json'));print('\n'.join(d.get('planned',[])))")
echo "$P"
for p in $P; do case "$p" in *push.md) echo "#### $p"; cat "$p";; esac; done
