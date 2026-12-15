#!/bin/bash
# #703: add wireguard-tools (Fedora 44 package) to the #703 template, then the WireGuard-through-qvm-connect-udp step
cd /root/e2e/L4
source ./lib.sh
while ! grep -q "p3 end" pipeline-p3.log 2>/dev/null; do sleep 60; done
T=e2e-l4-t703
qvm-start -q $T
r $T 'cat > /root/wg.rpm' < rpms/wireguard-tools-1.0.20260223-1.fc44.x86_64.rpm
r $T 'sha256sum /root/wg.rpm; dnf -y -q --disablerepo="*" install /root/wg.rpm 2>&1 | tail -2; rpm -q wireguard-tools qubes-core-agent' > logs/s703-wg-install.log 2>&1
qvm-shutdown --wait -q $T
export LOCALDNS=1 SNET=
./s703.sh wg-stockdom0 e2e-l4-t703 > logs/s703-wg.log 2>&1
for vm in e2e-l4-uc e2e-l4-us; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
echo "p3e end $(date -u +%FT%TZ)"
