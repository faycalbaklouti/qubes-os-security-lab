#!/bin/sh
J=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE
for f in done/EXP-U13-ver-builderv2-copy-out-isolation-pr.md held/IF4-usb-proxy-port-lock-11120.md held/IF8-qubes-core-admin-client-10313.md held/IF8-qubes-core-admin-client-10960.md held/EXP-U13-ver-builderv2-publish-fixes-pr.json; do
  echo "################ $f"; head -c 2500 $J/$f; echo
done
echo "################ tracker 1962"
cd /srv/qubes-lab/tracker && git grep -n -E "qubes-issues#1962|issues/1962" -- ':!proofs/QubesOS__qubes-app-linux-split-ssh__agent-filter' | head -12
echo "################ actions log 1962"
grep -rn "1962" /srv/qubes-lab/runs/completion-20261212/ACTIONS.md 2>/dev/null | head -5
ls /srv/qubes-lab/runs/completion-20261212/ | grep -i -E "action|ledger" | head
