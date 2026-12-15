#!/bin/bash
# Normal qrexec use with the installed dom0 packages: k1_regression.sh <stock|patched>
set -u
L=$1
D=/root/completion-20261212/EXP-U21
VM=e2e-u21-k1
LOG=$D/regression-$L.log
exec > >(tee "$LOG") 2>&1
echo "== regression label=$L host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0
printf '#!/bin/sh\nexec cat\n' > /etc/qubes-rpc/u21.Echo && chmod 755 /etc/qubes-rpc/u21.Echo
echo "u21.Echo * $VM @adminvm allow" > /etc/qubes/policy.d/10-u21-test.policy
qvm-shutdown --wait --force "$VM" 2>/dev/null; qvm-start "$VM"
echo "-- 1. dom0 -> qube, output and exit code"
qvm-run -p "$VM" 'echo hello-from-qube; exit 3'; echo "qvm-run exit status $? (expected 3)"
echo "-- 2. dom0 -> qube, 5 MiB stdin checksum"
head -c 5242880 /dev/urandom > "$D/in.bin"; echo "dom0 sha256 $(sha256sum < "$D/in.bin" | cut -c1-64)"
echo "qube sha256 $(qvm-run -p "$VM" 'sha256sum' < "$D/in.bin" | cut -c1-64)"
echo "-- 3. dom0 <- qube, 20 MiB stdout checksum"
echo "got      $(qvm-run -p "$VM" 'head -c 20971520 /dev/zero' | sha256sum | cut -c1-64)"
echo "expected $(head -c 20971520 /dev/zero | sha256sum | cut -c1-64)"
echo "-- 4. qube -> dom0 service (dom0 side runs process_io as the service)"
qvm-run -p "$VM" 'echo ping-to-dom0 | qrexec-client-vm @adminvm u21.Echo; echo "qrexec-client-vm exit status $?"'
qvm-run -p "$VM" 'head -c 2097152 /dev/urandom > /tmp/x; sha256sum < /tmp/x | cut -c1-64; qrexec-client-vm @adminvm u21.Echo < /tmp/x | sha256sum | cut -c1-64'
echo "-- 5. reader closes early while the qube stays alive (ends normally once the remote exits)"
timeout 60 qvm-run -p "$VM" 'head -c 104857600 /dev/zero' | head -c 1000 | wc -c; echo "pipeline status ${PIPESTATUS[*]} (timeout = 124)"
rm -f /etc/qubes-rpc/u21.Echo /etc/qubes/policy.d/10-u21-test.policy "$D/in.bin"
echo "== end $(date -u +%FT%TZ)"
