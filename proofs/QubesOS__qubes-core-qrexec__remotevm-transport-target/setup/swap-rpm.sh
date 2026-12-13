#!/bin/bash
# Install one set of the three dom0 packages and restart the policy daemon.
# usage: swap-rpm.sh fixed | stock | official     (directories under /root/adv20/rpms)
set -u
SET=${1:?fixed, stock or official}
cd "/root/adv20/rpms/$SET" || exit 1
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
echo "before: $(rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 | tr '\n' ' ')"
sha256sum ./*.rpm
rpm -Uvh --oldpackage ./*.rpm 2>&1 | grep -v '^$'
echo "rpm exit code ${PIPESTATUS[0]}"
systemctl restart qubes-qrexec-policy-daemon
sleep 2
echo "after:  $(rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 | tr '\n' ' ')"
echo "policy daemon: $(systemctl is-active qubes-qrexec-policy-daemon), qubesd: $(systemctl is-active qubesd)"
rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0
echo "rpm -V exit code $? (no lines above means every packaged file matches its package)"
sha256sum /usr/lib/python3*/site-packages/qrexec/policy/parser.py
grep -n 'service=' /usr/lib/python3*/site-packages/qrexec/policy/parser.py
