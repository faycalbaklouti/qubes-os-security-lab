#!/bin/sh
set -eu
Q=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE
LD=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-doc
for n in 1787 1788; do
  id=RESUBMIT-CODE-doc-$n
  for d in items claimed done held; do
    if ls $Q/$d 2>/dev/null | grep -q "^$id"; then echo "ALREADY THERE: $d/$id"; exit 3; fi
  done
  python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['id']==sys.argv[2] and d['kind']=='pr-revision' and d['not_before']==''" $LD/queue/$id.json $id
  cp $LD/queue/$id.json $Q/items/.$id.json.tmp
  mv $Q/items/.$id.json.tmp $Q/items/$id.json
  echo "queued $Q/items/$id.json $(sha256sum < $Q/items/$id.json | cut -c1-16) $(date -u +%FT%TZ)"
done
