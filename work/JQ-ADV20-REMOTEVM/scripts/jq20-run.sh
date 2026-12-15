#!/bin/bash
# Independent judge rerun (JQ-ADV20-REMOTEVM): stock, fix as a file patch, stock again.
set -u
export P=e2e-jq20
K=/root/jq20
SP=/usr/lib/python3.13/site-packages/qrexec/policy
echo "== start $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-qrexec qubes-core-qrexec-dom0 qubes-core-dom0
echo "== rpm -V before:"; rpm -V qubes-core-qrexec qubes-core-qrexec-dom0 qubes-core-qrexec-libs; echo "rpm -V exit $?"
bash $K/repro-setup.sh || { echo "SETUP FAILED"; exit 2; }
echo; echo "######## ARM 1: official packages"; bash $K/repro-run.sh; echo "arm1 exit $?"
exec 9>/root/e2e/LOCK
flock -w 900 9 || { echo "LOCK busy, stopping before the swap"; bash $K/repro-cleanup.sh; exit 3; }
echo "$(date -u +%FT%TZ) JQ-ADV20 SWAP START qrexec/policy/parser.py <- remotevm-transport-target fix (file patch), restored after" >> /root/e2e/SWAP.log
mkdir -p $K/orig && cp -p $SP/parser.py $K/orig/ && cp -p $SP/__pycache__/parser.cpython-313*.pyc $K/orig/ && ls -la $K/orig
python3 $K/apply_fix.py $SP/parser.py --dry-run && python3 $K/apply_fix.py $SP/parser.py
systemctl restart qubes-qrexec-policy-daemon; systemctl is-active qubes-qrexec-policy-daemon
sha256sum $SP/parser.py; grep -n 'transport_rpc}+' $SP/parser.py
echo; echo "######## ARM 2: same packages, parser.py with the fix"; bash $K/repro-run.sh; echo "arm2 exit $?"
cp -p $K/orig/parser.py $SP/parser.py && cp -p $K/orig/parser.cpython-313*.pyc $SP/__pycache__/
systemctl restart qubes-qrexec-policy-daemon; systemctl is-active qubes-qrexec-policy-daemon
echo "== rpm -V after restore:"; rpm -V qubes-core-qrexec qubes-core-qrexec-dom0 qubes-core-qrexec-libs; echo "rpm -V exit $?"
echo "$(date -u +%FT%TZ) JQ-ADV20 SWAP END parser.py and .pyc restored from backup (rpm -V same as before)" >> /root/e2e/SWAP.log
flock -u 9; exec 9>&-
echo; echo "######## ARM 3: official file restored"; bash $K/repro-run.sh; echo "arm3 exit $?"
bash $K/repro-cleanup.sh
echo "== done $(date -u +%FT%TZ)"
