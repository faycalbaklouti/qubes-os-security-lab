#!/bin/bash
# Start the interleaved A/B in the R4.3 lab dom0: four sessions with 316 qubes, then 200 qubes removed and four with 116.
set -u
E=/srv/e2e/REV-1046-BEN-20261218
C="ssh -F $E/r43/vm/mux/ssh_config dom0"
echo "== aws host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) load $(cat /proc/loadavg) $(date -u +%FT%TZ)"
$C 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) kernel $(uname -r) xen $(xl info xen_version) ksm_run $(cat /sys/kernel/mm/ksm/run) load $(cat /proc/loadavg)"
echo "qubes $(qvm-ls --raw-list | wc -l), libvirt domains $(virsh -c xen:/// list --all --name | grep -c .), running: $(qvm-ls --running --raw-list | tr "\n" " ")"
cat /root/rev1046/ORIG_RPM /root/rev1046/LAST_QUBE /root/rev1046/BASE_QUBES
systemd-run --unit rev1046-ab bash -c "bash /root/rev1046/ab-run.sh; bash /root/rev1046/to116.sh"
sleep 3; systemctl is-active rev1046-ab'
