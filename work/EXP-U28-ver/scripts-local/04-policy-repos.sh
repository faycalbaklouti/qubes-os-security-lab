#!/bin/bash
echo "== dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
for f in /etc/qubes/policy.d/10-lab-updates.policy /etc/qubes/policy.d/30-qrx-smoke.policy /etc/qubes/policy.d/35-compat.policy /etc/qubes/policy.d/50-config-input.policy /etc/qubes/policy.d/50-config-updates.policy; do echo "---- $f"; cat $f; done
echo "---- 90-default.policy lines for ConnectTCP / Filecopy"
grep -n -E "ConnectTCP|Filecopy|UpdatesProxy" /etc/qubes/policy.d/*.policy
echo "== dom0 repos"; grep -E "^\[|^enabled" /etc/yum.repos.d/qubes-dom0.repo | paste - - 
echo "== template repos"; ls /etc/qubes/repo-templates/ /etc/qubes/repo-templates/keys/ 2>&1; grep -E "^\[|^enabled|^baseurl|^gpgkey|^metalink" /etc/qubes/repo-templates/qubes-templates.repo | head -30
echo "== qubes state"; qvm-ls --running --raw-data --fields name,state,memory 2>&1
echo "== updatevm"; qubes-prefs updatevm; qubes-prefs default_template; qubes-prefs default_netvm
echo "== QMSK in dom0"; ls -la /usr/share/qubes/*.asc /etc/pki/rpm-gpg/ 2>&1 | head -20
echo "== sys-net net check"; timeout 120 qvm-run -p sys-net 'ip -4 -o addr show | cut -c1-80; curl -s -o /dev/null -m 20 -w "https qubes-os.org from sys-net: %{http_code}\n" https://www.qubes-os.org/; rpm -q qubes-core-agent tcpdump socat' 2>&1
