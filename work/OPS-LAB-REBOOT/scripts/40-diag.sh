#!/bin/bash
# OPS-LAB-REBOOT (resume): read-only follow-up from the aws host (mux login timing, then dom0-diag.sh); changes nothing.
set -u
L=/srv/qubes-lab/runs/completion-20261212/OPS-LAB-REBOOT
D=/srv/qubes-lab/vm/mux
cd "$L"
TS=$(date -u +%Y%m%dT%H%M%SZ)
stamp() { date -u +%T; }

{
echo "### mux login timing at aws load $(cut -d' ' -f1-3 /proc/loadavg) (16 vCPU host)"
t0=$(date +%s)
echo "$(stamp) single session start"
timeout 300 ssh -F $D/ssh_config dom0 'echo "dom0 answered at $(date -u +%T)"'
echo "$(stamp) single session rc=$? after $(( $(date +%s) - t0 )) s"
echo
echo "$(stamp) 3 concurrent sessions start (timeout 300 s each)"
t0=$(date +%s)
for i in 1 2 3; do
  ( timeout 300 ssh -F $D/ssh_config dom0 "echo session-$i answered at \$(date -u +%T)"; echo "$(stamp) session-$i rc=$?" ) &
done
wait
echo "$(stamp) 3 concurrent sessions done after $(( $(date +%s) - t0 )) s; aws load $(cut -d' ' -f1-3 /proc/loadavg)"
echo "leftover tunnel clients on aws: $(pgrep -c -f 'mux/dom0.cm -W')"
} > "40-mux-timing-$TS.txt" 2>&1

{
echo "### scripts/dom0-diag.sh run in dom0 through the mux"
timeout 900 ssh -F $D/ssh_config dom0 'cat > /root/e2e/ops-lab-reboot-diag.sh && bash /root/e2e/ops-lab-reboot-diag.sh; rc=$?; rm -f /root/e2e/ops-lab-reboot-diag.sh; exit $rc' < scripts/dom0-diag.sh
echo "rc=$?"
} > "41-diag-$TS.txt" 2>&1
echo "DONE $TS"
