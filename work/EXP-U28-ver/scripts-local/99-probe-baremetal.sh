#!/bin/bash
# read-only probe; every command has its own timeout
t() { timeout 8 "$@" 2>&1; }
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) now=$(date -u +%FT%TZ) up_since=$(t uptime -s) load=$(cut -d' ' -f1-3 /proc/loadavg)"
echo "== qubesd:"; t systemctl show qubesd -p ActiveState -p SubState -p NRestarts -p ExecMainStartTimestamp -p ActiveEnterTimestamp | tr '\n' ' '; echo
t journalctl -u qubesd --since "-20 min" --no-pager -o short-iso | tail -n 14 | cut -c1-230
echo "== lock holders:"; for p in $(timeout 8 fuser /root/e2e/LOCK 2>/dev/null); do timeout 8 ps -o pid=,etimes=,args= -p $p 2>/dev/null | cut -c1-170; done
echo "== SWAP.log tail:"; t tail -n 6 /root/e2e/SWAP.log | cut -c1-230
echo "== rpm -V of the core packages:"; t rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client | head -8; echo "(rpm -V rc=$?)"; t rpm -q qubes-core-dom0 qubes-core-qrexec-dom0
echo "== mine:"
echo "qubes.xml mentions of u28v: $(t grep -c u28v /var/lib/qubes/qubes.xml)"
echo "policy files named u28v: $(ls /etc/qubes/policy.d/ | grep -c u28v)"
echo "dirs named u28v in /var/lib/qubes: $(ls /var/lib/qubes/appvms /var/lib/qubes/vm-templates 2>/dev/null | grep -c u28v)"
echo "dm devices named u28v: $(ls /dev/mapper 2>/dev/null | grep -c u28v)"
ls -d /root/e2e/u28v 2>&1 | tail -1
echo "== lvm processes running:"; t ps -eo pid=,etimes=,args= | grep -E "[l]vs|[l]vm |[l]vcreate|[l]vremove|[v]gs|[p]vs" | cut -c1-150 | head -8
echo "== xl list:"; t xl list | cut -c1-80 | head -14
