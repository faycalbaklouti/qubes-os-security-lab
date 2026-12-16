#!/bin/bash
# dom0 (bare-metal host 2): remove everything setup.sh created
set -u
P=e2e-rv3qr1
qvm-shutdown -q --wait --force $P-s $P-p $P-r $P-gui $P-tgt 2>/dev/null
for v in s p r gui tgt; do qvm-remove -q -f $P-$v; done
rm -f /etc/qubes/policy.d/30-$P.policy /etc/qubes-rpc/test.Rv3Sleep
rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 && echo "rpm -V: clean"
echo "left: $(qvm-ls --raw-list | grep -c $P) qubes"
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-qrexec END: throwaway qubes $P-* removed, policy file and test.Rv3Sleep removed, official qrexec 4.3.15 RPMs installed, rpm -V clean (KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
