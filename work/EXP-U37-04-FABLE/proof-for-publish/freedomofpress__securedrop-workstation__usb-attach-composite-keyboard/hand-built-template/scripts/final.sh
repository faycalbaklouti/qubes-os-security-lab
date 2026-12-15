#!/bin/bash
K=/root/proof
L=$K/logs
exec >>"$L/final.log" 2>&1
echo "===== final $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "--- packages not fully installed in the rebuilt template (read from sd-devices, which runs on it)"
timeout 300 qvm-run -p -u root sd-devices 'dpkg -l | awk "NR>5 && \$1 != \"ii\" {print \$1, \$2, \$3}"; dpkg --audit 2>&1 | head -8'
echo "--- f01 patched policy: a non-SecureDrop qube's own default-disposable open (sys-net, default_dispvm=$(qvm-prefs sys-net default_dispvm))"
install -m 0664 -o root -g root "$K"/policy/stock/*.policy /etc/qubes/policy.d/
install -m 0664 -o root -g root "$K"/policy/f01-patched/*.policy /etc/qubes/policy.d/
sleep 3
sha256sum /etc/qubes/policy.d/32-securedrop-*.policy
since=$(date '+%F %T')
timeout 300 qvm-run -p sys-net 'timeout 120 qrexec-client-vm @dispvm qubes.OpenInVM </dev/null; echo "sys-net qrexec-client-vm @dispvm qubes.OpenInVM rc=$?"'
sleep 3
journalctl --since "$since" --no-pager -o short-iso | grep -E " -> " | grep OpenInVM | tail -3
install -m 0664 -o root -g root "$K"/policy/stock/*.policy /etc/qubes/policy.d/
echo "--- stock policy restored"
sha256sum /etc/qubes/policy.d/3[126]-securedrop-*.policy
echo "STAGE_DONE final $(date -u +%FT%TZ)"
