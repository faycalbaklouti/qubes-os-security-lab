#!/bin/sh
J=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE
for f in held/IF4-usb-proxy-port-lock-11120-spaced.md held/IF8-qubes-core-admin-client-10313-spaced.md; do
  echo "################ $f"; ls -la $J/$f; head -c 1800 $J/$f; echo
done
echo "################ grep 10960 in IF5-9323"; grep -n -E "10960|10313" $J/held/IF5-9323-pr.md | head -5
echo "################ items states"; for f in IF4-usb-proxy-port-lock-11120-spaced IF8-qubes-core-admin-client-10313-spaced IF8-qubes-core-admin-client-10960-spaced; do ls -la $J/items/$f.json $J/held/$f.md 2>&1; python3 -c "import json;d=json.load(open('$J/items/$f.json'));print(d.get('not_before'), d.get('status'), (d.get('notes') or '')[:300])"; done
echo "################ README states"; grep -n -i -E "held|items/" $J/README.md | head -20
