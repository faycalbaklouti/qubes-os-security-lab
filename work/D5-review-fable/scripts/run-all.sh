#!/bin/bash
# Lane D5: every run of this review, one tree per container. Run on the AWS host.
R=/srv/qubes-lab/runs/completion-20261212
W=$R/D5-review-fable
L=$R/D-onion-grater-hsdesc
IMG=localhost/whonix-frontier-test:trixie
cd "$W" || exit 1

d5() {  # label tree [extra args]
  label=$1; tree=$2; shift 2
  podman run --rm --cap-add NET_ADMIN -v $L:/lane:ro -v $tree:/t:ro -v $W:/w:Z $IMG \
    python3 /w/probes/d5_probes.py --lane-test /lane/tests/test_hsdesc_isolation.py --og /t/usr/lib/onion-grater \
    --profiles /t/usr/share/doc/onion-grater-merger/examples --label $label --json /w/logs/d5-probes-$label.json "$@" \
    > logs/d5-probes-$label.log 2> logs/d5-probes-$label.stderr
  echo "d5 probes $label rc=$?"
}
live() {  # script label tree
  podman run --rm --cap-add NET_ADMIN -v $3:/t:ro -v $W:/w:Z $IMG \
    python3 /w/probes/$1.py --og /t/usr/lib/onion-grater --profiles /t/usr/share/doc/onion-grater-merger/examples \
    --label $2 --out /w/logs/${1/_/-}-$2 > logs/${1/_/-}-$2.log 2>&1
  echo "$1 $2 rc=$?"
}
verify() {  # label tree: lane D3's two defect reproducers against one tree
  podman run --rm --cap-add NET_ADMIN -v $R/D2-onion-grater-final:/d2:ro -v $L:/lane:ro \
    -v $R/D3-review-carbon:/out:ro -v $2:/t:ro $IMG bash -c "
    for a in 10.137.0.1 10.137.0.11 10.137.0.12; do ip addr add \$a/32 dev lo; done; ip link set lo up
    python3 /out/verify_defects_and_fix.py d1 /t/usr/lib/onion-grater $1; echo d1 rc=\$?
    python3 /out/verify_defects_and_fix.py d2 /t/usr/lib/onion-grater $1; echo d2 rc=\$?" 2>&1 \
    | grep -v "connected: \|disconnected: " > logs/verify-$1.log
  echo "verify $1: $(grep -c PASS logs/verify-$1.log) pass, $(grep -c FAIL logs/verify-$1.log) fail"
}

podman run --rm --cap-add NET_ADMIN -v $L:/lane:ro -v $R/D-review-fable:/rev:ro -v $W:/w:Z $IMG bash /w/scripts/in-container-rerun.sh
podman run --rm --cap-add NET_ADMIN -v $R/D2-onion-grater-final:/d2:ro -v $L:/lane:ro -v $R/D3-review-carbon:/out:ro $IMG \
  python3 /out/verify_defects_and_fix.py > logs/rerun-verify-defects.log 2>&1; echo "D3 reproducers rc=$?"
d5 d3 $W/og-d3-full
d5 d3nit $W/og-d3-nit
d5 simple $W/og-simple
d5 d2 $R/D2-onion-grater-final/og
live live_order d3 $W/og-d3-full
live live_order simple $W/og-simple
live live_order d3nit $W/og-d3-nit
live live_watch d3 $W/og-d3-full
verify simple $W/og-simple
verify d3nit $W/og-d3-nit
echo ALL DONE
