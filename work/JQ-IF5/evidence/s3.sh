#!/bin/bash
J=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE
W=/srv/qubes-lab/runs/completion-20261212/JQ-IF5/work
echo "== boot $(cat /proc/sys/kernel/random/boot_id) $(hostname) $(date -u +%FT%TZ)"
echo "######## spaced items (target, not_before)"
for f in $J/items/*-spaced.json; do python3 -c "import json,sys; m=json.load(open(sys.argv[1])); print(sys.argv[1].split('/')[-1], '|', m.get('target','')[:110], '| not_before', m.get('not_before'))" $f; done
echo "######## other queued items naming our two repos"
grep -l "qubes-core-admin-client\|qubes-core-agent-linux" $J/items/*.json | xargs -n1 basename
echo "######## done/held records mentioning the repos (recent)"; ls -t $J/done $J/held | head -40
cd $W/cal
echo "######## 59736122 full message"; git log -1 --format=%B 59736122
echo "######## setup-ip resolved handling"; grep -n "" network/setup-ip | sed -n '50,95p'
echo "######## nm-30-qubes.conf"; cat network/nm-30-qubes.conf
echo "######## deterministic check"; python3 $W/../chk9582.py
