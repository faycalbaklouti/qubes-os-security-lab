#!/bin/bash
set -u
E=/srv/e2e/REV-1046-BEN-20261218
C="ssh -F $E/r44/vm/mux/ssh_config dom0"
echo "== aws host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) load $(cat /proc/loadavg) $(date -u +%FT%TZ)"
pgrep -af qemu-system | grep -o -- '-name [^ ]*'
scp -q -F $E/r44/vm/mux/ssh_config $E/r44/r44load.tgz dom0:/root/r44load.tgz
$C 'set -u; rm -rf /root/rev1046-load; tar xzf /root/r44load.tgz -C /root && mv /root/r44load /root/rev1046-load && rm /root/r44load.tgz
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo none) nproc $(nproc) load $(cat /proc/loadavg)"
rpm -q qubes-core-dom0 python3 xen-hypervisor libvirt-daemon-driver-libxl | tr "\n" " "; echo
echo "qubes $(qvm-ls --raw-list | wc -l), running: $(qvm-ls --running --raw-list | tr "\n" " ")"
qvm-check vault && cat /root/rev1046-load/stock/TREE /root/rev1046-load/fix/TREE
sha256sum /root/rev1046-load/stock/qubes/app.py /root/rev1046-load/fix/qubes/app.py | cut -c1-16
systemd-run --unit rev1046-load bash -c "SIZES=\"16 116 316\" OUT=/root/rev1046-load/results bash /root/rev1046-load/bm-ab.sh /root/rev1046-load 5"
sleep 5; systemctl is-active rev1046-load; head -5 /root/rev1046-load/results/bm-ab.log'
