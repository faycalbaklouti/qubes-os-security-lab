#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/K1b-e2e-community-kits/work/v4l
S="ssh -q -i vmkey -p 22841 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 t@127.0.0.1"
cfg() {
  VMTIMEOUT=600 ./run-vm.sh serial-cfg-$1.log & Q=$!
  for i in $(seq 60); do $S true 2>/dev/null && break; sleep 3; done
  if [ $1 = off ]; then $S 'echo "GRUB_CMDLINE_LINUX_DEFAULT=\"\$GRUB_CMDLINE_LINUX_DEFAULT hardened_usercopy=off\"" | sudo tee /etc/default/grub.d/99-k1b.cfg; sudo update-grub 2>&1 | tail -1'
  else $S 'sudo rm -f /etc/default/grub.d/99-k1b.cfg; sudo update-grub 2>&1 | tail -1'; fi
  $S "sudo poweroff"; wait $Q
}
cfg off
./v4l-drive.sh D-stock-nohardened:stock/poc-mjpeg E-patched-nohardened:patched/poc-mjpeg,patched/poc-default
cfg on
echo all-done
