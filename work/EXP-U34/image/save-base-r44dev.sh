#!/bin/bash
# EXP-U34: save the powered-off u34 lab disk as a new read-only base image next to the existing 4.3.2 base (never
# overwrites), record its sha256, and put a fresh qcow2 overlay on it as the lab disk for the regression runs.
set -eu
B=/srv/e2e/base/base-r44dev-20261214.qcow2
S=/srv/e2e/u34/vm/u34.qcow2
K=/srv/e2e/u34/vm/u34-installed.qcow2
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
if [ -f /srv/e2e/u34/vm/qemu.pid ] && kill -0 "$(cat /srv/e2e/u34/vm/qemu.pid)" 2>/dev/null; then echo "lab u34 still running"; exit 1; fi
[ -e "$B" ] && { echo "$B exists, not overwriting"; exit 1; }
df -h /srv/e2e | tail -1
qemu-img info "$S" | grep -E 'virtual size|disk size|backing'
qemu-img convert -O qcow2 "$S" "$B.partial"
mv "$B.partial" "$B"
chmod 444 "$B"
qemu-img info "$B" | grep -E 'virtual size|disk size|backing'
( cd /srv/e2e/base && sha256sum "$(basename $B)" | tee "$(basename $B .qcow2).sha256" )
mv "$S" "$K"
qemu-img create -q -f qcow2 -b "$B" -F qcow2 "$S"
qemu-img info "$S" | grep -E 'disk size|backing file'
ls -la /srv/e2e/base/
echo SAVE_DONE
