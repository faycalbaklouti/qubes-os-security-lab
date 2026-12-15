#!/bin/bash
# Lane D5: live watch check (merged default + Bisq profile, real merger). usage: run-live-watch2.sh <label> <tree>
R=/srv/qubes-lab/runs/completion-20261212
W=$R/D5-review-fable
IMG=localhost/whonix-frontier-test:trixie
cd "$W" || exit 1
watch() {
  podman run --rm --cap-add NET_ADMIN -v $2:/t:ro -v $R/D-review-fable/probes:/revp:ro -v $W:/w:Z $IMG \
    python3 /w/probes/live_watch.py --og /t/usr/lib/onion-grater --profiles /t/usr/share/doc/onion-grater-merger/examples \
    --default-profile /revp/30_whonix-default.yml --merger /t/usr/lib/onion-grater-merger \
    --label $1 --out /w/logs/live-watch2-$1 > logs/live-watch2-$1.log 2>&1
  echo "live watch $1 rc=$?"
}
watch "$@"
