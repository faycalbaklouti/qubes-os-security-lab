#!/usr/bin/env bash
set -euo pipefail

VM_NAME="${1:-XL-001N-verify-r44}"
IMAGE="${2:-xen44}"
BUILD="${3:-release}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
trap 'xenlab stop "$VM_NAME" >/dev/null 2>&1 || true' EXIT

xenlab start "$VM_NAME" "$IMAGE" "$BUILD"
xenlab ssh "$VM_NAME" 'xl info; cat /sys/kernel/mm/ksm/run' < /dev/null
xenlab ssh "$VM_NAME" 'rm -rf /opt/xtf/tests/x44-0003-norm /opt/xtf/tests/x44-0003-02' < /dev/null
xenlab copy "$VM_NAME" "$SCRIPT_DIR/xtf/x44-0003-norm" /opt/xtf/tests/
xenlab copy "$VM_NAME" "$SCRIPT_DIR/xtf/x44-0003-02" /opt/xtf/tests/
xenlab ssh "$VM_NAME" 'make -C /opt/xtf TESTS="tests/x44-0003-norm tests/x44-0003-02" -j4' < /dev/null

xenlab xtf "$VM_NAME" test-pv64-x44-0003-norm
xenlab ssh "$VM_NAME" 'sleep 1; xl list' < /dev/null

for i in 1 2 3; do
    xenlab xtf "$VM_NAME" test-pv64-x44-0003-02
    xenlab ssh "$VM_NAME" 'sleep 1; xl list; xl debug-keys q; xl dmesg | tail -n 40' < /dev/null
done
