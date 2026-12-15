#!/bin/bash
# Install a qubes-core-dom0 RPM in dom0 and restart qubesd. Called with /root/e2e/LOCK held.
# usage: swap.sh <rpm> <note for SWAP.log>
set -eu
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib.sh
R=$1 NOTE=$2
echo "[swap] $(ts) before: $(rpm -q qubes-core-dom0)"
rpm -K "$R" | tail -1
quiet_for_qubesd
rpm -Uvh --oldpackage --replacepkgs --quiet "$R"
systemctl restart qubesd
waitqubesd
echo "[swap] $(ts) after: $(rpm -q qubes-core-dom0)  qubesd: $(systemctl is-active qubesd)"
echo "$(ts) $LANE SWAP $(rpm -q qubes-core-dom0) ($NOTE)" >> /root/e2e/SWAP.log
sha256sum /etc/qubes/policy.d/90-default.policy
rpm -V qubes-core-dom0 | grep -v "^.......T" | head -5; echo "[rpm -V end]"
