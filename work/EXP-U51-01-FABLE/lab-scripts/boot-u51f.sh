#!/bin/bash
set -u
LAB=u51f
DIR=/srv/e2e/$LAB; VM=$DIR/vm
date -u +%FT%TZ
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "ALREADY_RUNNING"; exit 0; fi
if ! sh /srv/e2e/scripts/lab-capacity.sh 11; then echo "NO_CAPACITY"; exit 3; fi
mkdir -p "$VM"
[ -f "$VM/$LAB.qcow2" ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 "$VM/$LAB.qcow2"
LAB_SMP=4 LAB_MEM=10240 /srv/e2e/scripts/boot-lab.sh "$LAB"
echo "BOOT_RC=$?"
date -u +%FT%TZ
