#!/bin/bash
# RESUBMIT-CODE-linux-utils-w2: remove this lane's throwaway qubes, templates, test policy and dom0 files from a shared host.
set -u
D=/root/e2e/luw2
OUT=/root/e2e/luw2-cleanup.log
exec >> "$OUT" 2>&1
qwait() { local i; for i in $(seq 240); do qvm-check -q dom0 2>/dev/null && return 0; sleep 5; done; echo "qubesd did not answer for 20 minutes"; exit 1; }
echo "== $(date -u +%FT%TZ) cleanup start, boot_id $(cat /proc/sys/kernel/random/boot_id)"
mkdir -p /root/e2e/luw2-records && cp -a "$D"/*.log "$D"/sum-* "$D"/tree-* /root/e2e/luw2-records/ 2>/dev/null
qwait
for v in s1 s2 c1 c2 b1 b2 r1 r2 bk x1; do
    q=e2e-luw2-$v
    qvm-check -q "$q" 2>/dev/null || continue
    qvm-shutdown -q --wait "$q" 2>/dev/null
    qwait; qvm-remove -f "$q" && echo "removed $q"
done
for t in t-crc t-both t-rev; do
    q=e2e-luw2-$t
    qvm-check -q "$q" 2>/dev/null || continue
    qvm-shutdown -q --wait "$q" 2>/dev/null
    qwait; qvm-remove -f "$q" && echo "removed $q"
done
echo "qubes left with luw2 in the name: $(qvm-ls --raw-list | grep -c luw2)"
flock -w 3600 /root/e2e/LOCK rm -f /etc/qubes/policy.d/30-e2e-luw2.policy
ls /etc/qubes/policy.d/ | grep -c luw2 | sed 's/^/policy files left with luw2 in the name: /'
rm -rf "$D" /root/e2e/luw2-setup-stock.sh
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-linux-utils-w2 NOTE END: throwaway qubes e2e-luw2-* and templates e2e-luw2-t-* removed, /etc/qubes/policy.d/30-e2e-luw2.policy and /root/e2e/luw2 removed (logs kept in /root/e2e/luw2-records); no package change" >> /root/e2e/SWAP.log
echo "CLEANUP DONE $(date -u +%FT%TZ)"
