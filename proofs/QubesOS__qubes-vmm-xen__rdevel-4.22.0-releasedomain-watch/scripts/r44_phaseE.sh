#!/bin/bash
set -u
echo "=== phase E (FINDING-03): restore the stock R4.4 permission with xenstore-chmod over the dom0 socket, $(date -u +%FT%T.%3NZ)"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
command -v xenstore-chmod; rpm -qf "$(command -v xenstore-chmod)"
pid=$(pidof xenstored); echo "xenstored before: pid=$pid"
python3 /root/xenver2/xs_dom0.py get-perms @releaseDomain
t0=$(date -u '+%F %T')
timeout 20 xenstore-chmod @releaseDomain n0 r32757; echo "xenstore-chmod exit=$?"
sleep 2
echo "xenstored after: pid=$(pidof xenstored || echo none)"
journalctl -b --no-pager --since "$t0" 2>/dev/null | grep -i -E "xenstored|segfault|core" | tail -12
coredumpctl --no-pager list /usr/sbin/xenstored 2>/dev/null | tail -3
timeout 10 systemctl status xenstored --no-pager 2>&1 | sed -n 1,8p
echo "=== phase E end $(date -u +%FT%T.%3NZ)"
