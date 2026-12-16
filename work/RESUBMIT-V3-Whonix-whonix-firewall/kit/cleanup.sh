#!/bin/bash
set -u
for p in $(pgrep -f 'qvm-run --no-gui -p -u root rv3wfw'); do kill "$p" 2>/dev/null; done
for vm in rv3wfw-ws rv3wfw-gw; do qvm-kill "$vm" 2>/dev/null; done
for i in $(seq 1 30); do
  [ "$(qvm-ls --raw-data --fields STATE rv3wfw-ws rv3wfw-gw | sort -u)" = Halted ] && break
  sleep 2
done
for vm in rv3wfw-ws rv3wfw-gw; do qvm-remove -f "$vm" 2>&1 | tail -1; done
rm -f /etc/qubes/policy.d/09-rv3wfw.policy
rm -rf /root/kit-rv3wfw
echo "$(date -u +%FT%TZ) RESUBMIT-V3-Whonix-whonix-firewall END: live run not completed (rv3wfw-ws did not finish booting in 30 min; dom0 free memory under 300 MB); throwaway qubes rv3wfw-gw and rv3wfw-ws removed, /etc/qubes/policy.d/09-rv3wfw.policy and /root/kit-rv3wfw removed; templates and dom0 packages unchanged (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
echo "vms_left=$(qvm-ls --raw-data --fields NAME | grep -c rv3wfw) policy_left=$(ls /etc/qubes/policy.d/ | grep -c rv3wfw)"
tail -1 /root/e2e/SWAP.log | cut -c1-120
