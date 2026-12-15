#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-24 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
ps -eo pid,etime,args | grep -E "qvm-start|qvm-run|qubes-vm-update -T" | grep -v grep | cut -c1-160 | head -6; echo "--- template processes"; timeout 120 qvm-run -p --no-gui -u root fedora-44-xfce 'ps -eo pid,etime,pcpu,args --sort=-pcpu | head -8; tail -5 /var/log/qubes/qubes-update/*.log 2>/dev/null | tail -8; ls -la /run/qubes-update 2>/dev/null | head' 2>&1 | cut -c1-200; echo "--- cp qube console"; tail -5 /var/log/xen/console/guest-e2e-exp-u51-cp.log 2>/dev/null | cut -c1-200; tail -3 /var/log/qubes/qrexec.e2e-exp-u51-cp.log 2>/dev/null; xl list | tail -n +2 | awk '{print $1, $3, $6}'
