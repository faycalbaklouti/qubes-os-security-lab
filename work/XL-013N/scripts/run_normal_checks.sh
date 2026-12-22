#!/usr/bin/env bash
set -euo pipefail

R=/srv/qubes-lab/runs/completion-20261212/XL-013N
IMG="${1:?usage: run_normal_checks.sh xen44|xen43 release|debug}"
BUILD="${2:?usage: run_normal_checks.sh xen44|xen43 release|debug}"
TAG="${IMG}-${BUILD}"
VM="XL-013N-${TAG}"

echo "=== Starting $VM ($IMG $BUILD) ==="
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab stop "$VM" >/dev/null 2>&1 || true
trap 'xenlab stop "$VM" >/dev/null 2>&1 || true' EXIT

xenlab start "$VM" "$IMG" "$BUILD"
cp "/srv/qubes-lab/xenlab/run/${VM}/info" "$R/logs/${TAG}-vm-info.log"

xenlab copy "$VM" "$R/scripts/dom0_collect.sh" /root/dom0_collect.sh
xenlab copy "$VM" "$R/scripts/xl013n-mm-normal" /opt/xtf/tests/

xenlab ssh "$VM" "bash /root/dom0_collect.sh $BUILD" < /dev/null | tee "$R/logs/${TAG}-info.log"
xenlab ssh "$VM" "xl dmesg" < /dev/null > "$R/logs/${TAG}-dmesg.log"
xenlab ssh "$VM" "head -n 60 /proc/iomem" < /dev/null > "$R/logs/${TAG}-iomem.log"

xenlab ssh "$VM" '
  set -e
  make -C /opt/xtf TESTS=tests/xl013n-mm-normal -j4
  echo "=== Baseline test-pv64-example ==="
  /opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
  for run in 1 2 3; do
    echo "=== Normal-use check run $run ==="
    /opt/xtf/xtf-runner --results-mode=logfile test-pv64-xl013n-mm-normal
  done
' < /dev/null | tee "$R/logs/${TAG}-xtf-normal.log"

cp "/srv/qubes-lab/xenlab/run/${VM}/serial.log" "$R/logs/${TAG}-serial.log"
xenlab stop "$VM"
trap - EXIT
echo "=== Finished and stopped $VM ==="
