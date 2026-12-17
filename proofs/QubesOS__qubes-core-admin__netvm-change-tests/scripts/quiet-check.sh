#!/bin/bash
# prints QUIET when /root/e2e/LOCK is free, no other lane has a process younger than 2 hours under /root/e2e,
# and qubesd served no call for other lanes' qubes in the last 3 minutes; BUSY with the reasons otherwise
lock=$(flock -n /root/e2e/LOCK -c 'echo free' 2>/dev/null || echo held)
lanes=$(for p in /proc/[0-9]*; do c=$(readlink $p/cwd 2>/dev/null); case $c in /root/e2e/RESUBMIT-V3-core-admin-1029*|'') continue;; /root/e2e/*) ;; *) continue;; esac; [ "$(ps -o etimes= -p ${p#/proc/} 2>/dev/null | tr -d ' ')" -lt 7200 ] 2>/dev/null && echo "${c#/root/e2e/}"; done | cut -d/ -f1 | sort -u | tr '\n' ' ')
calls=$(journalctl -u qubesd --since "-3min" --no-pager -o cat 2>/dev/null | grep -E "vm\.[a-z0-9-]+" -o | grep -v -E "vm\.(e2e-r1029t|test-inst)" | sort -u | tr '\n' ' ')
if [ "$lock" = free ] && [ -z "$lanes" ] && [ -z "$calls" ]; then echo "QUIET $(date -u +%FT%TZ)"; else echo "BUSY $(date -u +%FT%TZ) lock=$lock lanes=[$lanes] calls=[$calls]"; fi
