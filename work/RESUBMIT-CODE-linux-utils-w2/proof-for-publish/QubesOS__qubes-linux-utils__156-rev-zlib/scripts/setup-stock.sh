#!/bin/bash
# qubes-linux-utils test: throwaway stock qubes and a test policy on a shared bare-metal host.
set -euo pipefail
LANE=qubes-linux-utils test
POL=/etc/qubes/policy.d/30-test.policy
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm $(cat /sys/kernel/mm/ksm/run)"
for v in test-s1 test-s2; do
  qvm-check -q "$v" 2>/dev/null && { echo "$v exists already"; continue; }
  qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= --prop memory=1000 --prop maxmem=1000 --prop vcpus=2 "$v"
  qvm-tags "$v" add test
  qvm-volume resize "$v:private" 4GiB
done
qvm-start -q test-s1
qvm-run -q -u root --pass-io test-s1 'rpm -q qubes-utils-libs qubes-utils qubes-core-agent zlib-ng-compat; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2; ldd /usr/lib64/libqubes-rpc-filecopy.so.2; uname -r; grep -c pclmulqdq /proc/cpuinfo'
qvm-shutdown -q --wait test-s1
echo "== qubes ready $(date -u +%FT%TZ); waiting for /root/e2e/LOCK to add $POL"
flock /root/e2e/LOCK sh -c "test -e $POL || { printf 'qubes.Filecopy * @tag:test @tag:test allow\n' > $POL && chmod 0644 $POL; }"
cat $POL
echo "POLICY READY $(date -u +%FT%TZ)"
