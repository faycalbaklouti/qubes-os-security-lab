#!/bin/bash
# throwaway qubes for the PR 365 live test; no dom0 package change
set -u
D=/root/e2e/RV3DLM365; L2=/root/e2e/L2
T=e2e-rv3dlm-tpl; A=e2e-rv3dlm-a; Bq=e2e-rv3dlm-b
note(){ echo "$(date -u +%FT%TZ) RESUBMIT-V3-desktop-linux-manager NOTE $*" >> /root/e2e/SWAP.log; }
echo "setup $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) free_memory $(xl info | awk '/free_memory/{print $3}') MiB"
note "START: throwaway qubes $T (clone of fedora-44-xfce with qubes-gui-agent 4.4.2 built from main), $A and $Bq (AppVMs of it, no netvm) for a clipboard test; no dom0 package change in this step (boot_id $(cat /proc/sys/kernel/random/boot_id))"
qvm-ls --raw-list | grep -qx $T || qvm-clone -q fedora-44-xfce $T || { echo "clone failed"; exit 1; }
qvm-prefs $T netvm ""
qvm-start -q $T || { echo "template start failed"; exit 1; }
for p in qubes-gui-agent qubes-gui-agent-xfce pipewire-qubes; do
  f=$L2/rpms/gamain/$p-4.4.2-1.gamain.fc44.x86_64.rpm
  qvm-run -p -u root $T "cat > /tmp/$(basename $f)" < $f
done
qvm-run -p -u root $T 'rpm -Uvh /tmp/*.gamain.fc44.x86_64.rpm 2>&1 | tail -4; rpm -q qubes-gui-agent qubes-gui-agent-xfce pipewire-qubes'
qvm-shutdown --wait $T
for v in $A $Bq; do
  qvm-ls --raw-list | grep -qx $v || qvm-create -q --class AppVM --template $T --label orange --property netvm="" $v
done
qvm-prefs $Bq label blue
for v in $A $Bq; do
  qvm-start -q $v
  qvm-run -p $v 'cat > /home/user/l2e_clip.py' < $D/l2e_clip.py
  echo "$v: $(qvm-run -p $v 'rpm -q qubes-gui-agent')"
done
note "setup done: $T $A $Bq created"
echo "SETUP-DONE"
