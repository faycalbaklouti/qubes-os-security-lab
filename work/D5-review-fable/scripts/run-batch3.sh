#!/bin/bash
# Lane D5, third batch: slow-Tor probes with the fixed M3 timing (three runs each), and the NEWNYM watch check on live Tor.
R=/srv/qubes-lab/runs/completion-20261212
W=$R/D5-review-fable
L=$R/D-onion-grater-hsdesc
IMG=localhost/whonix-frontier-test:trixie
cd "$W" || exit 1
d5() {
  podman run --rm --cap-add NET_ADMIN -v $L:/lane:ro -v $2:/t:ro -v $W:/w:Z $IMG \
    python3 /w/probes/d5_probes.py --skip-m10 --lane-test /lane/tests/test_hsdesc_isolation.py --og /t/usr/lib/onion-grater \
    --profiles /t/usr/share/doc/onion-grater-merger/examples --label $1 --json /w/logs/d5-slow-$1.r$3.json \
    > logs/d5-slow-$1.r$3.log 2> logs/d5-slow-$1.r$3.stderr
  echo "d5 slow $1 r$3 rc=$?"
}
watch() {
  podman run --rm --cap-add NET_ADMIN -v $2:/t:ro -v $R/D-review-fable/probes:/revp:ro -v $W:/w:Z $IMG \
    python3 /w/probes/live_watch.py --og /t/usr/lib/onion-grater --profiles /t/usr/share/doc/onion-grater-merger/examples \
    --default-profile /revp/30_whonix-default.yml --merger /t/usr/lib/onion-grater-merger \
    --label $1 --out /w/logs/live-watch2-$1 > logs/live-watch2-$1.log 2>&1
  echo "live watch $1 rc=$?"
}
watch d3 $W/og-d3-full
for r in 1 2 3; do d5 d3 $W/og-d3-full $r; d5 d3nit $W/og-d3-nit $r; d5 simple $W/og-simple $r; done
echo BATCH3 DONE
