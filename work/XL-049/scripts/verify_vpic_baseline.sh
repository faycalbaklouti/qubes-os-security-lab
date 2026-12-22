#!/usr/bin/env bash
# Read-only source/symbol check and normal-use XTF baseline for X44-0064-01 (XL-049).
# Does not generate or run any hypervisor-crash trigger.
set -euo pipefail

VM_NAME="${1:-XL-049-r44}"
IMAGE="${2:-xen44}"
BUILD="${3:-release}"

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start "$VM_NAME" "$IMAGE" "$BUILD"
trap 'xenlab stop "$VM_NAME" || true' EXIT

cat "/srv/qubes-lab/xenlab/run/$VM_NAME/info"
xenlab ssh "$VM_NAME" "cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run; xl info" < /dev/null
xenlab ssh "$VM_NAME" "objdump -d --disassemble=vpic_intercept_pic_io /usr/lib/debug/xen-syms-4.22.0" < /dev/null
xenlab ssh "$VM_NAME" "objdump -d --disassemble=vpic_intack /usr/lib/debug/xen-syms-4.22.0" < /dev/null

xenlab xtf "$VM_NAME" test-pv64-example
xenlab xtf "$VM_NAME" test-hvm32-example
xenlab xtf "$VM_NAME" test-hvm64-example
xenlab dmesg "$VM_NAME"
