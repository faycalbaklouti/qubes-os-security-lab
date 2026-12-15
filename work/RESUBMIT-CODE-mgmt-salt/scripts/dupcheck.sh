#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
Q=$R/JUDGE-QUEUE
echo "== items naming mgmt-salt#50 or mgmt-salt/pull/50"
grep -l -E 'qubes-mgmt-salt#50|qubes-mgmt-salt/pull/50|qubes-mgmt-salt__50' $Q/items/*.json 2>/dev/null
echo "== done/held/claimed for those"
ls $Q/done $Q/held $Q/claimed 2>/dev/null | grep -i -E 'mgmt-salt-50|RESUBMIT' | head -20
echo "== RESUBMIT lanes"
ls -d $R/RESUBMIT-* 2>/dev/null | head -60
echo "== items of kind pr-revision / pr-keep (format examples)"
grep -l -E '"kind": *"(pr-revision|pr-keep)"' $Q/items/*.json 2>/dev/null | tail -5
echo "== submissions.md header"
sed -n 1,12p /srv/qubes-lab/tracker/docs/submissions.md | cut -c1-300
echo "== ISSUE-FIX-CLAIMS mentions"
grep -n -i -E 'mgmt-salt|10243|11412' $R/ISSUE-FIX-CLAIMS.txt 2>/dev/null | head
echo "== council dirs for RESUBMIT"
ls $R/COUNCIL 2>/dev/null | grep -i -E 'RESUBMIT' | head -20
