#!/bin/bash
# The three arms of the regression test in one run, in dom0 of the calling system:
# official packages (as installed), packages built with the fix, official packages again.
# Also runs one extra case per arm: the RemoteVM named by UUID.
L=/root/adv20/logs/three-arm-sequence
mkdir -p $L
. /root/adv20/run/poc-lib.sh
U=$(qvm-prefs a20-vault-remote uuid)

arm() {
    P=a20 bash /root/adv20/run/repro-run.sh > "$L/$1-regression-test.txt" 2>&1
    echo "exit code $?" >> "$L/$1-regression-test.txt"
    { header; run_case "$1-remotevm-by-uuid" a20-work "qrexec-client-vm uuid:$U test.Where+direct"; } > "$L/$1-uuid-target.txt" 2>&1
    tail -n 2 "$L/$1-regression-test.txt"
}

echo "arm 1: $(rpm -q qubes-core-qrexec)"
arm 1-official
bash /root/adv20/run/swap-rpm.sh fixed > $L/2-install-fixed.txt 2>&1
echo "arm 2: $(rpm -q qubes-core-qrexec)"
arm 2-fixed
bash /root/adv20/run/swap-rpm.sh official > $L/3-install-official.txt 2>&1
echo "arm 3: $(rpm -q qubes-core-qrexec)"
arm 3-official-again
echo SEQUENCE_DONE
