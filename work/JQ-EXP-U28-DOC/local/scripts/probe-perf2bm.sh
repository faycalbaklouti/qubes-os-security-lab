#!/bin/bash
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) now=$(date -u +%FT%TZ) load=$(cut -d' ' -f1-3 /proc/loadavg)"
cat /etc/qubes-release
systemctl show qubesd -p ActiveState -p SubState -p ExecMainStartTimestamp | tr '\n' ' '; echo
echo "KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
xl info | grep -E "^(total_memory|free_memory|xen_version|xen_extra)"
echo "--- LOCK holders:"
for p in /proc/[0-9]*; do ls -l $p/fd 2>/dev/null | grep -q '/root/e2e/LOCK' && echo "  pid=${p#/proc/} $(tr '\0' ' ' < $p/cmdline | cut -c1-150)"; done
echo "--- SWAP.log tail:"; tail -5 /root/e2e/SWAP.log 2>/dev/null
echo "--- qubes:"; qvm-ls --raw-data --fields name,state,class,template,netvm,label 2>&1 | head -60
echo "--- name checks:"; for q in untrusted mytcp-service mytcp-service-bis test-vm vault work; do qvm-check -q $q 2>/dev/null && echo "$q EXISTS" || echo "$q free"; done
echo "--- policy.d:"; ls -la /etc/qubes/policy.d/
echo "--- templates:"; qvm-ls --raw-data --fields name,class 2>/dev/null | grep -i template
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client scrypt tar gzip
df -h / /var/lib/qubes 2>/dev/null | tail -2
