#!/bin/bash
# runs inside localhost/whonix-frontier-test:trixie; /w = this lane, /lane = D lane (ro), /rev = review (ro)
cd /w
OG=/w/og/usr/lib/onion-grater
PR=/w/og/usr/share/doc/onion-grater-merger/examples
python3 /lane/tests/test_hsdesc_isolation.py --og $OG --profiles $PR --label final > logs/lane-harness.log 2>&1; echo "lane harness rc=$?"
python3 /rev/probes/review_probes.py --lane-test /lane/tests/test_hsdesc_isolation.py --og $OG --profiles $PR \
  --default-profile /rev/probes/30_whonix-default.yml --label final --json logs/probes.json > logs/probes.log 2>logs/probes.stderr; echo "probes rc=$?"
if ! command -v sudo >/dev/null; then printf "#!/bin/sh\nexec \"\$@\"\n" > /usr/local/bin/sudo; chmod +x /usr/local/bin/sudo; fi
D=/lane/src/dist-ai
ONION_GRATER_REPO=/w/og PATH=$D/usr/bin:$PATH $D/usr/bin/onion-grater-tests > logs/dist-ai-tests.log 2>&1; echo "dist-ai rc=$?"
ONION_GRATER_REPO=/w/og PATH=$D/usr/bin:$PATH $D/usr/bin/onion-grater-tests-e2e > logs/dist-ai-e2e.log 2>&1; echo "e2e rc=$?"
python3 /rev/probes/live_tor_test.py --og $OG --profiles $PR --label final --out /w/logs/live-final > logs/live-final.log 2>&1; echo "live rc=$?"
