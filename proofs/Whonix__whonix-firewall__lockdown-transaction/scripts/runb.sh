#!/bin/bash
cd /root/completion-20261212/EXP-U15-ver
exec > runb.log 2>&1
for vm in sys-whonix anon-whonix; do qvm-run --no-gui -p -u root $vm 'tar -x -C /run/u15 && chmod 755 /run/u15/*.sh /run/u15/*.py' < kit01.tar; done
for i in $(seq 1 30); do s=$(qvm-run --no-gui -p -u root anon-whonix 'systemctl is-active whonix-firewall' < /dev/null 2>/dev/null); [ "$s" = active ] && break; sleep 4; done
echo "$(date -u +%FT%TZ) anon-whonix whonix-firewall: $s"
echo "workstation Tor check before the run: $(qvm-run --no-gui -p -u user anon-whonix 'curl -s --max-time 90 https://check.torproject.org/api/ip' < /dev/null 2>&1)"
bash run01.sh B0-stock-19.5-1-baseline 1 baseline < /dev/null > /dev/null 2>&1
bash run01.sh B-stock-19.5-1 3 < /dev/null > /dev/null 2>&1
bash run01.sh B2-stock-19.5-1-direct 1 direct < /dev/null > /dev/null 2>&1
qvm-run --no-gui -p -u root sys-whonix 'bash /run/u15/lockdown-fn-test.sh' < /dev/null > B-stock-19.5-1/lockdown-fn-test.log 2>&1
echo "$(date -u +%FT%TZ) RUNB_DONE"
