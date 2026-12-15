#!/bin/bash
# D-review-fable probes on three trees at the same time (same host load), two rounds.
R=/srv/qubes-lab/runs/completion-20261212
W=$R/D5-review-fable
cd "$W" || exit 1
one() {  # label tree round
  podman run --rm --cap-add NET_ADMIN -v $R/D-onion-grater-hsdesc:/lane:ro -v $R/D-review-fable:/rev:ro -v $2:/t:ro -v $W:/w:Z \
    localhost/whonix-frontier-test:trixie python3 /rev/probes/review_probes.py --lane-test /lane/tests/test_hsdesc_isolation.py \
    --og /t/usr/lib/onion-grater --profiles /t/usr/share/doc/onion-grater-merger/examples \
    --default-profile /rev/probes/30_whonix-default.yml --label $1 --json /w/logs/cmp-probes-$1.r$3.json \
    > logs/cmp-probes-$1.r$3.log 2> logs/cmp-probes-$1.r$3.stderr
}
for r in 1 2; do
  uptime > logs/cmp-probes-load.r$r.txt
  one d3 $W/og-d3-full $r & one d2 $R/D2-onion-grater-final/og $r & one simple $W/og-simple $r & wait
done
echo CMP DONE
