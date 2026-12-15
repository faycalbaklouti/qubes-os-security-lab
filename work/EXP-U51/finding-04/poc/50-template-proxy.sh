#!/bin/bash
exec 2>&1
echo "=== EXP-U51 50-template-proxy $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

T=fedora-44-xfce
echo "### template prefs and dom0 policy"; qvm-prefs $T netvm; qvm-service $T updates-proxy-setup 2>&1; grep -h UpdatesProxy /etc/qubes/policy.d/*.policy | grep -v '^#'
qvm-prefs $T qrexec_timeout 600
qvm-start $T 2>&1 | tail -1
qvm-run -p --no-gui -u root $T 'grep -h -i proxy /etc/dnf/dnf.conf /etc/yum.repos.d/*.repo 2>/dev/null | sort -u | head -5
curl -s -m 20 -o /dev/null -w "direct https://example.com/: %{http_code}\n" https://example.com/ || echo "direct https://example.com/: failed (exit $?)"
for u in https://example.com/ https://github.com/ https://www.torproject.org/ http://neverssl.com/ https://mirrors.fedoraproject.org/; do curl -s -m 90 -o /dev/null -w "via updates proxy $u: %{http_code}\n" --proxy http://127.0.0.1:8082 $u || echo "via updates proxy $u: failed (exit $?)"; done' 2>&1
qvm-shutdown --wait $T

