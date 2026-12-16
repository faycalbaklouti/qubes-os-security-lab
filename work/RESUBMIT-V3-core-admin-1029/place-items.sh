#!/bin/bash
# Runs on the lab host: shows the queue state of this lane's three ids, then places the items.
set -u
Q=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE
LD=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029
cd "$Q" || exit 2
for id in RESUBMIT-V3-core-admin-1029-vmm-xen-pr RESUBMIT-V3-core-admin-1029-stubdom-pr RESUBMIT-V3-core-admin-PR-1029-reply-ben; do
    echo "$id: items=$([ -e items/$id.json ] && echo yes || echo no) held=$([ -e held/$id.md ] && echo yes || echo no) done=$([ -e done/$id.md ] && echo yes || echo no) claimed=$([ -e claimed/$id ] && echo yes || echo no)"
done
[ "${1:-}" = place ] || exit 0
if [ -e items/RESUBMIT-V3-core-admin-PR-1029-reply-ben.json ]; then
    cp -p items/RESUBMIT-V3-core-admin-PR-1029-reply-ben.json "$LD/queue/previous-RESUBMIT-V3-core-admin-PR-1029-reply-ben.json"
fi
for id in RESUBMIT-V3-core-admin-1029-vmm-xen-pr RESUBMIT-V3-core-admin-1029-stubdom-pr RESUBMIT-V3-core-admin-PR-1029-reply-ben; do
    python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$LD/queue/$id.json" || { echo "bad json $id"; exit 3; }
    cp "$LD/queue/$id.json" "items/$id.json.tmp" && mv "items/$id.json.tmp" "items/$id.json" && echo "placed $id"
done
ls -la items/RESUBMIT-V3-core-admin-1029-*.json items/RESUBMIT-V3-core-admin-PR-1029-reply-ben.json
