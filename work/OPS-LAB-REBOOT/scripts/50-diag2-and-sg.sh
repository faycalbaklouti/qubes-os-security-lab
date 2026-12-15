#!/bin/bash
# OPS-LAB-REBOOT (resume): runs dom0-diag2.sh and dom0-sgfix.sh in dom0 as a transient systemd unit, so a dropped mux session can't cut the change short.
set -u
L=/srv/qubes-lab/runs/completion-20261212/OPS-LAB-REBOOT
D=/srv/qubes-lab/vm/mux
cd "$L"
TS=$(date -u +%Y%m%dT%H%M%SZ)
{
echo "### aws load $(cut -d' ' -f1-3 /proc/loadavg) at $(date -u +%T)"
echo "### dom0: systemd-run --unit=ops-lab-reboot-step: scripts/dom0-diag2.sh, then scripts/dom0-sgfix.sh"
cat scripts/dom0-diag2.sh scripts/dom0-sgfix.sh | timeout 3000 ssh -F $D/ssh_config dom0 'cat > /root/e2e/ops-lab-reboot-step.sh && systemd-run --quiet --unit=ops-lab-reboot-step --collect -p StandardOutput=truncate:/root/e2e/ops-lab-reboot-step.log bash /root/e2e/ops-lab-reboot-step.sh && while systemctl is-active --quiet ops-lab-reboot-step; do sleep 5; done; cat /root/e2e/ops-lab-reboot-step.log; rm -f /root/e2e/ops-lab-reboot-step.sh /root/e2e/ops-lab-reboot-step.log'
echo "rc=$? at $(date -u +%T); aws load $(cut -d' ' -f1-3 /proc/loadavg)"
} > "50-diag2-and-sg-$TS.txt" 2>&1
echo "DONE $TS"
