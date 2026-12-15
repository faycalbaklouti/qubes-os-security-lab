#!/bin/bash
# OPS-LAB-REBOOT (resume): read-only final state check over both dom0 paths. sys-net keeping domid 5 shows it has not restarted since the runtime SG-off change.
set -u
L=/srv/qubes-lab/runs/completion-20261212/OPS-LAB-REBOOT
S=/srv/qubes-lab/scripts
D=/srv/qubes-lab/vm/mux
cd "$L"
TS=$(date -u +%Y%m%dT%H%M%SZ)
{
echo "### final check from aws $(hostname) (boot_id $(cat /proc/sys/kernel/random/boot_id)), $(date -u +%FT%TZ), load $(cut -d' ' -f1-3 /proc/loadavg)"
echo
echo "\$ $S/dom0-exec-locked.sh '...' 240   (hvc1)"
$S/dom0-exec-locked.sh 'date -u +%FT%TZ; cat /proc/sys/kernel/random/boot_id; uname -r; xl list; qvm-ls --raw-data --fields NAME,STATE,KERNEL | grep -E "^sys-"; echo "sys-net kernel pref: $(qvm-prefs sys-net | grep -E "^kernel " | tr -s " ")"' 240
echo "rc=$?"
echo
echo "\$ ssh -F $D/ssh_config dom0 '...'   (SSH mux)"
t0=$(date +%s)
timeout 400 ssh -F $D/ssh_config dom0 'echo MUX_OK; cat /proc/sys/kernel/random/boot_id; uname -r'
echo "rc=$? after $(( $(date +%s) - t0 )) s"
} > "70-final-check-$TS.txt" 2>&1
echo "DONE $TS"
