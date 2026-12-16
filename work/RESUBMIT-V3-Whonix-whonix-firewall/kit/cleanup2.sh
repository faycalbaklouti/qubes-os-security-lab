#!/bin/bash
set -u
for i in $(seq 1 60); do pgrep -f 'bash /tmp/rv3wfw-cleanup.sh' >/dev/null || break; sleep 5; done
pkill -f 'bash /tmp/rv3wfw-cleanup.sh'
for round in 1 2 3; do
  for p in $(pgrep -f 'qvm-(run|start).*rv3wfw'); do kill "$p" 2>/dev/null; done
  for vm in rv3wfw-ws rv3wfw-gw; do
    qvm-check -q "$vm" 2>/dev/null || continue
    qvm-kill "$vm" 2>/dev/null
    for i in $(seq 1 30); do [ "$(qvm-ls --raw-data --fields STATE "$vm")" = Halted ] && break; sleep 2; done
    timeout 120 qvm-remove -f "$vm" 2>&1 | tail -1
  done
  [ "$(qvm-ls --raw-data --fields NAME | grep -c rv3wfw)" = 0 ] && break
done
rm -f /etc/qubes/policy.d/09-rv3wfw.policy /tmp/rv3wfw-cleanup.sh
rm -rf /root/kit-rv3wfw
left=$(qvm-ls --raw-data --fields NAME | grep -c rv3wfw)
echo "$(date -u +%FT%TZ) RESUBMIT-V3-Whonix-whonix-firewall END: live run not completed (rv3wfw-ws did not finish booting in 30 min; dom0 free memory under 300 MB); throwaway qubes rv3wfw-gw and rv3wfw-ws removed (left: $left), /etc/qubes/policy.d/09-rv3wfw.policy and /root/kit-rv3wfw removed; templates and dom0 packages unchanged (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
echo "CLEANUP2 vms_left=$left policy_left=$(ls /etc/qubes/policy.d/ | grep -c rv3wfw) xl=$(xl list | grep -c rv3wfw)"
