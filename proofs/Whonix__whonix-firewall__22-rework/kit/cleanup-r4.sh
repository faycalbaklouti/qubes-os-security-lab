#!/bin/bash
## usage (dom0): cleanup-r4.sh RESULT  -- remove the throwaway qubes, the deny policy and the kit; log END in SWAP.log
set -u
RESULT=$1
for p in $(pgrep -f 'live-r4.sh|run-all.sh|arm.sh|qvm-(run|start).* rv3wfw-(gw|ws)( |$)'); do kill "$p" 2>/dev/null; done
for round in 1 2 3; do
  for vm in rv3wfw-ws rv3wfw-gw; do
    qvm-check -q "$vm" 2>/dev/null || continue
    qvm-kill "$vm" 2>/dev/null
    for i in $(seq 1 30); do [ "$(qvm-ls --raw-data --fields STATE "$vm")" = Halted ] && break; sleep 2; done
    timeout 120 qvm-remove -f "$vm" 2>&1 | tail -1
  done
  [ "$(qvm-ls --raw-data --fields NAME | grep -cxE 'rv3wfw-(gw|ws)')" = 0 ] && break
done
rm -f /etc/qubes/policy.d/09-rv3wfw.policy
rm -rf /root/kit-rv3wfw
left=$(qvm-ls --raw-data --fields NAME | grep -cxE 'rv3wfw-(gw|ws)')
echo "$(date -u +%FT%TZ) RESUBMIT-V3-Whonix-whonix-firewall END: $RESULT; throwaway qubes rv3wfw-gw and rv3wfw-ws removed (left: $left), /etc/qubes/policy.d/09-rv3wfw.policy and /root/kit-rv3wfw removed; templates and dom0 packages unchanged (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
echo "CLEANUP vms_left=$left policy_left=$(ls /etc/qubes/policy.d/ | grep -c '09-rv3wfw\.') xl=$(xl list | grep -cE ' rv3wfw-(gw|ws) ')"
