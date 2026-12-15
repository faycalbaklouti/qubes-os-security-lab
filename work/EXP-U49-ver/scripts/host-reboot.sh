#!/bin/bash
set -uo pipefail
LAB=u49v; D=/srv/e2e/$LAB/vm/mux
echo "### host-reboot $(date -u +%FT%TZ) host=$(hostname)"
ssh -F $D/ssh_config -o ControlMaster=no -S $D/dom0.cm dom0-master 'echo "pre-reboot boot_id=$(cat /proc/sys/kernel/random/boot_id)"; qvm-shutdown --all --wait --timeout 240; sync; (sleep 2; systemctl reboot) >/dev/null 2>&1 &' || true
/srv/e2e/scripts/unlock-lab.sh $LAB
for i in $(seq 1 120); do
  out=$(python3 /srv/e2e/scripts/dom0-exec.py $LAB 'cat /proc/sys/kernel/random/boot_id; systemctl start sshd' 20 2>/dev/null | head -1)
  [ -n "$out" ] && { echo "dom0 up boot_id=$out after $((i*10)) s"; break; }
  sleep 10
done
ssh -F $D/ssh_config -S $D/dom0.cm -O exit dom0-master 2>/dev/null || true
rm -f $D/dom0.cm
/srv/e2e/$LAB/bin/master-up.sh
echo "HOST_REBOOT_DONE $(date -u +%FT%TZ)"
