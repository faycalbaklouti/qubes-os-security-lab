#!/bin/bash
# EXP-U15-ver: the rest of the finding 01 sequence. Run as root in dom0 of the private lab.
cd /root/completion-20261212/EXP-U15-ver
exec > seq2.log 2>&1
push() { qvm-run --no-gui -p -u root $1 'mkdir -p /run/u15/out && chmod 755 /run/u15 && chmod 1777 /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*.sh /run/u15/*.py' < kit01.tar; }
echo "$(date -u +%FT%TZ) 1. function-level test on stock"
push sys-whonix
qvm-run --no-gui -p -u root sys-whonix 'bash /run/u15/lockdown-fn-test.sh' < /dev/null > B-stock-19.5-1/lockdown-fn-test.log 2>&1
echo "$(date -u +%FT%TZ) 2. boot check on stock"
push sys-firewall
bash boot01.sh B3-stock-19.5-1-boot < /dev/null > /dev/null 2>&1
echo "$(date -u +%FT%TZ) 3. install the patched package into the template"
bash tmpl-install.sh C-fix-19.5-1 debs/whonix-firewall_19.5-1+expu15fix2_all.deb < /dev/null > /dev/null 2>&1
echo "$(date -u +%FT%TZ) 4. start the gateway and the workstation on the patched template"
bash gw-up.sh < /dev/null > C-fix-19.5-1/gateway-start.log 2>&1
for i in $(seq 1 30); do s=$(qvm-run --no-gui -p -u root anon-whonix 'systemctl is-active whonix-firewall' < /dev/null 2>/dev/null); [ "$s" = active ] && break; sleep 4; done
echo "anon-whonix whonix-firewall: $s; workstation Tor check before the run: $(qvm-run --no-gui -p -u user anon-whonix 'curl -s --max-time 90 https://check.torproject.org/api/ip' < /dev/null 2>&1)"
echo "$(date -u +%FT%TZ) 5. the same runs as on stock"
bash run01.sh C0-fix-19.5-1-baseline 1 baseline < /dev/null > /dev/null 2>&1
bash run01.sh C-fix-19.5-1 3 < /dev/null > /dev/null 2>&1
bash run01.sh C2-fix-19.5-1-direct 1 direct < /dev/null > /dev/null 2>&1
qvm-run --no-gui -p -u root sys-whonix 'bash /run/u15/lockdown-fn-test.sh' < /dev/null > C-fix-19.5-1/lockdown-fn-test.log 2>&1
echo "$(date -u +%FT%TZ) 6. boot check on the patched package"
bash boot01.sh C3-fix-19.5-1-boot < /dev/null > /dev/null 2>&1
echo "$(date -u +%FT%TZ) SEQ2_DONE"
