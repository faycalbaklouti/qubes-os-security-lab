#!/bin/bash
## dom0, root: create the throwaway gateway and workstation, push the kit, wait for Tor.
set -u
K=/root/kit
echo "$(date -u +%FT%TZ) START: Whonix/whonix-firewall#23 live run; throwaway AppVMs test-gw (whonix-gateway-18) and test-ws (whonix-workstation-18); .debs installed with dpkg inside the running qubes only, templates and dom0 unchanged; deny policy /etc/qubes/policy.d/09-test.policy; kit in /run/kit of sys-firewall and sys-net (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
printf '%s\n' '* * test-gw @anyvm deny' '* * test-ws @anyvm deny' > /etc/qubes/policy.d/09-test.policy
qvm-create --class AppVM --template whonix-gateway-18 --label red test-gw
qvm-prefs test-gw provides_network True; qvm-prefs test-gw netvm sys-firewall
qvm-prefs test-gw memory 600; qvm-prefs test-gw maxmem 1000
qvm-create --class AppVM --template whonix-workstation-18 --label red test-ws
qvm-prefs test-ws netvm test-gw; qvm-prefs test-ws memory 500; qvm-prefs test-ws maxmem 800
qvm-start test-gw && echo "test-gw started" || { echo "SETUP_FAILED gateway did not start"; exit 1; }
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
