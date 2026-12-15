#!/bin/bash
# BEN-11415-INVESTIGATE: private nested Qubes OS R4.4 lab "b11415" on aws4 (overlay on the R4.4 dev base image).
set -euo pipefail
L=${1:-b11415}
D=/srv/e2e/$L
mkdir -p "$D/vm/mux" "$D/logs"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
cat /srv/e2e/base/base-r44dev-20261214.sha256
[ -f "$D/vm/$L.qcow2" ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-r44dev-20261214.qcow2 -F qcow2 "$D/vm/$L.qcow2"
qemu-img info "$D/vm/$L.qcow2" | grep -E 'virtual size|backing file'
for f in id_ed25519 id_ed25519.pub known_hosts; do [ -f "$D/vm/mux/$f" ] || cp /srv/e2e/u34/vm/mux/$f "$D/vm/mux/$f"; done
sed "s#/srv/e2e/u34/#/srv/e2e/$L/#g; s#proxy.sh u34#proxy.sh $L#" /srv/e2e/scripts/r44dev/ssh_config.u34 > "$D/vm/mux/ssh_config"
chmod 600 "$D/vm/mux/ssh_config" "$D/vm/mux/id_ed25519" "$D/vm/mux/known_hosts"
LAB_SMP=8 LAB_MEM=16384 BOOT_TIMEOUT=1800 /srv/e2e/scripts/boot-lab-r44dev.sh "$L"
echo "BOOT_SCRIPT_DONE $(date -u +%FT%TZ)"
