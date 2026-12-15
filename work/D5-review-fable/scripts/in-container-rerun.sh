#!/bin/bash
# inside localhost/whonix-frontier-test:trixie; /w = lane D5, /lane = lane D (ro), /rev = D-review-fable (ro)
cd /w
OG=/w/og-d3-full/usr/lib/onion-grater
PR=/w/og-d3-full/usr/share/doc/onion-grater-merger/examples
python3 /lane/tests/test_hsdesc_isolation.py --og $OG --profiles $PR --label d3 > logs/rerun-lane-harness.log 2>&1; echo "lane harness rc=$?"
python3 /rev/probes/review_probes.py --lane-test /lane/tests/test_hsdesc_isolation.py --og $OG --profiles $PR \
  --default-profile /rev/probes/30_whonix-default.yml --label d3 --json logs/rerun-probes.json > logs/rerun-probes.log 2>logs/rerun-probes.stderr; echo "probes rc=$?"
rm -f /etc/onion-grater.d/*.yml
if ! command -v sudo >/dev/null; then printf '#!/bin/sh\nexec "$@"\n' > /usr/local/bin/sudo; chmod +x /usr/local/bin/sudo; fi
D=/lane/src/dist-ai
ONION_GRATER_REPO=/w/og-d3-full PATH=$D/usr/bin:$PATH $D/usr/bin/onion-grater-tests > logs/rerun-dist-ai-tests.log 2>&1; echo "dist-ai rc=$?"
ONION_GRATER_REPO=/w/og-d3-full PATH=$D/usr/bin:$PATH $D/usr/bin/onion-grater-tests-e2e > logs/rerun-dist-ai-e2e.log 2>&1; echo "e2e rc=$?"
rm -f /etc/onion-grater.d/*.yml
python3 /rev/probes/live_tor_test.py --og $OG --profiles $PR --label d3 --out /w/logs/live-d3 > logs/live-d3.log 2>&1; echo "live rc=$?"
