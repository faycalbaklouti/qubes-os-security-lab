#!/bin/bash
# EXP-U36-06C-20261217: private overlay lab u36c on the stopped, stock R4.4 image of PERF-855-BEN (read-only backing).
set -euo pipefail
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 18
[ -e /srv/e2e/p855/vm/qemu.pid ] && kill -0 "$(cat /srv/e2e/p855/vm/qemu.pid)" 2>/dev/null && { echo "p855 itself is running, stop"; exit 3; }
mkdir -p /srv/e2e/u36c/vm/mux /srv/e2e/u36c/scripts
cd /srv/e2e/u36c/vm
[ -f u36c.qcow2 ] || qemu-img create -f qcow2 -b /srv/e2e/p855/vm/p855.qcow2 -F qcow2 u36c.qcow2
qemu-img info -U u36c.qcow2 | grep -E "image|backing"
cp /srv/e2e/p855/scripts/boot-lab-p855.sh /srv/e2e/u36c/scripts/boot-lab-u36c.sh
cp /srv/e2e/p855/vm/mux/id_ed25519 /srv/e2e/p855/vm/mux/id_ed25519.pub /srv/e2e/p855/vm/mux/known_hosts mux/ 2>/dev/null || true
chmod 600 mux/id_ed25519
sed -e 's#/srv/e2e/p855/vm#/srv/e2e/u36c/vm#g' -e 's#/srv/e2e/pqs/vm#/srv/e2e/u36c/vm#g' /srv/e2e/pqs/vm/mux/ssh_config > mux/ssh_config
cat mux/ssh_config
cat > /srv/e2e/p855/IN-USE-AS-BACKING-FILE-u36c.txt <<EOF
$(date -u +%FT%TZ) EXP-U36-06C-20261217: /srv/e2e/u36c/vm/u36c.qcow2 is a qcow2 overlay on vm/p855.qcow2.
Do not boot p855 while /srv/e2e/u36c exists; the lane removes /srv/e2e/u36c and this note when it is done.
EOF
echo "L0 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) date=$(date -u +%FT%TZ)" | tee /srv/e2e/u36c/L0-before.txt
