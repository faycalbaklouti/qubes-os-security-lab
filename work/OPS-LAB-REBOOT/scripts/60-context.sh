#!/bin/bash
# OPS-LAB-REBOOT (resume): read-only; copies the host-load snapshot and the other lanes' notes that SUMMARY.md quotes into the lane dir.
set -u
L=/srv/qubes-lab/runs/completion-20261212/OPS-LAB-REBOOT
R=/srv/qubes-lab/runs/completion-20261212
cd "$L"
TS=$(date -u +%Y%m%dT%H%M%SZ)
{
echo "### aws host load snapshot (read-only), $(date -u +%FT%TZ), boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /proc/loadavg
echo "nproc: $(nproc)"
top -b -n 1 -o %CPU -w 200 | sed -n 1,24p | cut -c1-170
} > "52-aws-load-$TS.txt" 2>&1

{
echo "### Verbatim excerpts (grep -n) from other lanes' notes on aws, $(date -u +%FT%TZ)"
echo
echo "## $R/LABMUX/SUMMARY.md"
grep -n -E 'Reset 3|dom0_max_vcpus=4|Ten parallel|didn.t start at all|attempts from 12:54|PVH booted in 73 s|regression\. As a stopgap|\(`uname -r` 6\.18\.64-1|6\.18\.66 HVM is confirmed' $R/LABMUX/SUMMARY.md
echo
echo "## $R/INFRA-e2e1/SUMMARY.md (lines 61-80)"
sed -n '61,80p' $R/INFRA-e2e1/SUMMARY.md | nl -ba -v61
echo
echo "## $R/INFRA4/SUMMARY.md"
grep -n -E 'scatter-gather|sys-net PVH|qrexec_timeout 600' $R/INFRA4/SUMMARY.md
echo
echo "## $R/INFRA4/lab-e1000e-sg-off.rc (same file as INFRA-e2e1/lab-e1000e-sg-off.rc: $(cmp -s $R/INFRA4/lab-e1000e-sg-off.rc $R/INFRA-e2e1/lab-e1000e-sg-off.rc && echo identical || echo different))"
cat $R/INFRA4/lab-e1000e-sg-off.rc
echo
echo "## $R/E-lab-freshness/SUMMARY.md"
grep -n -E 'updatevm=sys-firewall|was set back' $R/E-lab-freshness/SUMMARY.md
echo
echo "## $R/D4-qw/SUMMARY.md"
grep -n -E 'main nested lab|plain TCP from|timed out intermittently' $R/D4-qw/SUMMARY.md
} > "53-other-lanes-excerpts.txt" 2>&1
echo "DONE $TS"
ls -l "$L"/52-* "$L"/53-*
