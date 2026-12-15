#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
for l in RESUBMIT-20261214 RESUBMIT-CODE-core-admin RESUBMIT-CODE-core-admin-w2a RESUBMIT-CODE-core-admin-w2c RESUBMIT-CODE-core-admin-w2d; do
  echo "=== $l"; ls -la $R/$l | head -40; echo "--- STATUS:"; cat $R/$l/STATUS 2>/dev/null; echo
done
echo "=== SEC-KIND item 1015"
cat $R/JUDGE-QUEUE/items/SEC-KIND-SWEEP-20261214-QubesOS-qubes-core-admin-1015.json
echo
echo "=== proofs"
for n in 1014 1015 1016 1017 1018; do echo "--- $n"; ls -la /srv/qubes-lab/tracker/proofs/QubesOS__qubes-core-admin__$n/ | head -40; done
echo "=== reset time"; date -u -d @1797256698 +%FT%TZ; date -u +%FT%TZ
echo "=== aws rate limit"
curl -s -m 30 https://api.github.com/rate_limit | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['resources']['core'], d['resources']['search'])"
