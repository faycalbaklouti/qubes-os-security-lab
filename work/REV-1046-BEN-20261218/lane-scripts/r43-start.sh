#!/bin/bash
set -u
E=/srv/e2e/REV-1046-BEN-20261218
bash $E/scripts/r43-ssh.sh > /dev/null 2>&1
C="ssh -F $E/r43/vm/mux/ssh_config dom0"
timeout 60 $C true || { echo "R43_SSH_FAILED"; exit 1; }
echo "== aws host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) load $(cat /proc/loadavg) $(date -u +%FT%TZ)"
scp -q -F $E/r43/vm/mux/ssh_config $E/r43/stage43.tgz $E/r43/qubes-core-dom0-4.3.51-1.fc41.noarch.rpm dom0:/root/
$C 'set -u; rm -rf /root/rev1046; tar xzf /root/stage43.tgz -C /root && mv /root/qubes-core-dom0-4.3.51-1.fc41.noarch.rpm /root/rev1046/rpms/ && rm /root/stage43.tgz
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo none) nproc $(nproc) load $(cat /proc/loadavg)"
rpm -q qubes-core-dom0 qubes-core-admin-client python3 xen-hypervisor libvirt-daemon-driver-libxl kernel | tr "\n" " "; echo
echo "qubes $(qvm-ls --raw-list | wc -l): $(qvm-ls --raw-list | tr "\n" " ")"
echo "running: $(qvm-ls --running --raw-list | tr "\n" " ")"
echo "libvirt domains: $(virsh -c xen:/// list --all --name | grep -c .)"
qubes-prefs updatevm; qubes-prefs default_template; qvm-prefs sys-firewall netvm
ls /root/rev1046 /root/rev1046/rpms
systemd-run --unit rev1046-setup bash /root/rev1046/setup-r43.sh
sleep 3; systemctl is-active rev1046-setup; cat /root/rev1046/results/setup.log'
