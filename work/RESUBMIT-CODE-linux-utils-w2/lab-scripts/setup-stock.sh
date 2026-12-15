#!/bin/bash
# RESUBMIT-CODE-linux-utils-w2: throwaway stock qubes and a test policy on a shared bare-metal host.
set -euo pipefail
LANE=RESUBMIT-CODE-linux-utils-w2
POL=/etc/qubes/policy.d/30-e2e-luw2.policy
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm $(cat /sys/kernel/mm/ksm/run)"
for v in e2e-luw2-s1 e2e-luw2-s2; do
  qvm-check -q "$v" 2>/dev/null && { echo "$v exists already"; continue; }
  qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= --prop memory=1000 --prop maxmem=1000 --prop vcpus=2 "$v"
  qvm-tags "$v" add e2e-luw2
  qvm-volume resize "$v:private" 4GiB
done
qvm-start -q e2e-luw2-s1
qvm-run -q -u root --pass-io e2e-luw2-s1 'rpm -q qubes-utils-libs qubes-utils qubes-core-agent zlib-ng-compat; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2; ldd /usr/lib64/libqubes-rpc-filecopy.so.2; uname -r; grep -c pclmulqdq /proc/cpuinfo'
qvm-shutdown -q --wait e2e-luw2-s1
echo "== qubes ready $(date -u +%FT%TZ); waiting for /root/e2e/LOCK to add $POL"
flock /root/e2e/LOCK sh -c "test -e $POL || { printf 'qubes.Filecopy * @tag:e2e-luw2 @tag:e2e-luw2 allow\n' > $POL && chmod 0644 $POL; }"
cat $POL
echo "POLICY READY $(date -u +%FT%TZ)"
