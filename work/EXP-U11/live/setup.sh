#!/bin/bash
# EXP-U11: clone the stock QWT Windows qube and make a sender qube (own e2e-u11-* qubes only)
mkdir -p /root/e2e/EXP-U11; cd /root/e2e/EXP-U11
exec >> setup.log 2>&1
echo "=== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
Q=/root/e2e/L7/qw
qvm-check e2e-u11-win 2>/dev/null || $Q qvm-clone e2e-l7-win e2e-u11-win
qvm-check e2e-u11-snd 2>/dev/null || $Q qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property memory=600 --property maxmem=600 e2e-u11-snd
cat > /etc/qubes/policy.d/29-e2e-u11.policy <<'P'
qubes.Filecopy  * e2e-u11-snd e2e-u11-win allow
qubes.OpenURL   * e2e-u11-snd e2e-u11-win allow
qubes.OpenInVM  * e2e-u11-snd e2e-u11-win allow
qubes.Filecopy  * e2e-u11-win e2e-u11-snd allow
e2e.U11Echo     * e2e-u11-win e2e-u11-snd allow
e2e.U11Evil     * e2e-u11-win e2e-u11-snd allow
P
qvm-ls --raw-data --fields NAME,STATE,CLASS | grep u11
echo done
