#!/bin/bash
## dom0: resume setup after the workstation start timed out on a loaded host.
set -u
K=/root/kit
qvm-prefs test-ws qrexec_timeout 600
qvm-start test-ws && echo "test-ws started" || { echo "SETUP_FAILED workstation did not start"; exit 1; }
for vm in test-gw test-ws sys-firewall sys-net; do
  tar cf - -C $K/vm . | qvm-run --no-gui -p -u root $vm 'mkdir -p /run/kit/out && tar xf - -C /run/kit && echo "kit in $(hostname)"'
done
qvm-prefs test-gw ip | qvm-run --no-gui -p -u root sys-firewall 'cat > /run/kit/gw-ip'
for i in $(seq 1 120); do
  out=$(qvm-run --no-autostart --no-gui -p -u root test-gw 'python3 /run/kit/torstat.py' < /dev/null 2>&1)
  echo "$out" | grep -q 'PROGRESS=100' && echo "$out" | grep -q 'circuit-established=1' && { echo "Tor ready after $((i*5)) s"; break; }
  sleep 5
done
echo "$out" | grep -q 'PROGRESS=100' || { echo "SETUP_FAILED Tor not ready"; echo "$out"; exit 1; }
echo "$out"
xl info | grep free_memory
echo SETUP_DONE
