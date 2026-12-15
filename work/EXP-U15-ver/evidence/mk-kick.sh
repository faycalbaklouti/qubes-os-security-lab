#!/bin/bash
cd /root/completion-20261212/EXP-U15-ver
exec > mk-kick.log 2>&1
echo "$(date -u +%FT%TZ) create u15-kick (StandaloneVM from whonix-gateway-18, no netvm)"
qvm-create --class StandaloneVM --template whonix-gateway-18 --label red u15-kick; echo "qvm-create: exit $?"
qvm-prefs u15-kick netvm ''
qvm-prefs u15-kick memory 800
qvm-prefs u15-kick maxmem 1500
qvm-prefs u15-kick qrexec_timeout 600
qvm-start u15-kick < /dev/null; echo "qvm-start: exit $?"
qvm-run --no-gui -p -u root u15-kick 'mkdir -p /root/u15/debs /run/u15/out && chmod 755 /run/u15 && chmod 1777 /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*' < kit02.tar; echo "kit02: exit $?"
for f in debs/security-misc-shared_*.deb; do qvm-run --no-gui -p -u root u15-kick "cat > /root/u15/debs/$(basename $f)" < $f; done
qvm-run --no-gui -p -u root u15-kick 'echo "vm=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"; dpkg-query -W -f="\${Package} \${Version}\n" security-misc-shared uwt helper-scripts whonix-firewall; cd /root/u15/debs && sha256sum *.deb; ls /run/u15' < /dev/null
echo "$(date -u +%FT%TZ) MK_KICK_DONE"
