#!/bin/bash
# restore.sh: put the official 4.3.20 qubes-gui-daemon set back under the dom0 lock and log it in SWAP.log
set -u
R=/root/e2e/RV3GD
exec 9>/root/e2e/LOCK; flock -w 1800 9 || { echo "LOCK busy"; exit 3; }
echo "== $(date -u +%FT%TZ) lock taken, boot_id $(cat /proc/sys/kernel/random/boot_id)"
bash $R/pkg.sh set $R/stock '^qubes-(gui|audio)' 2>&1 | grep -i -E 'Updating|Downgrading|Installing|error|fail|semodule' | grep -v -i debuginfo | sed 's/^/   /'
bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | sed 's/^/   /'
v=clean
for p in qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; do
    out=$(rpm -V $p 2>&1); echo "   rpm -V $p: ${out:-clean}"; [ -n "$out" ] && v=DIRTY
done
echo "   qubes-gui-daemon module in the SELinux store: $(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$') (was 0)"
echo "$(date -u +%FT%TZ) RESUBMIT-V3-gui-daemon SWAP END (by hand after t190v3.sh was stopped and its exit handler did not run) restored the official 4.3.20 RPMs: $(rpm -q qubes-gui-daemon), qubes-guid sha256 $(sha256sum /usr/bin/qubes-guid | cut -c1-16), rpm -V $v, qubes-gui-daemon SELinux module in the store: $(semodule -l 2>/dev/null | grep -c '^qubes-gui-daemon$') (was 0); test qubes halted" >> /root/e2e/SWAP.log
echo RESTORE-DONE
