#!/bin/bash
cd "$(dirname "$0")" || exit 1
exec > locked.log 2>&1
echo "QUEUED $(date -u +%FT%TZ)"
flock -w 3600 /root/e2e/LOCK flock -w 900 /root/e2e/LOCK.display bash -c '
    note() { echo "$(date -u +%FT%TZ) EXP-U50-01-FABLE NOTE $*" >> /root/e2e/SWAP.log; }
    echo "LOCKED $(date -u +%FT%TZ)"
    note "START: throwaway qubes untrusted-test and vault-test (fedora-44-xfce, no netvm) and /etc/qubes/policy.d/29-e2e-prompt-check.policy for a confirmation-prompt check on stock packages; no package change; uses the screen under LOCK.display (boot_id $(cat /proc/sys/kernel/random/boot_id))"
    timeout 1500 bash run.sh > run.log 2>&1
    rc=$?
    left=$(for q in untrusted-test vault-test; do qvm-check -q $q 2> /dev/null && echo -n "$q "; done; [ -e /etc/qubes/policy.d/29-e2e-prompt-check.policy ] && echo -n "policy-file")
    note "END: run.sh exit $rc; left on the host: ${left:-nothing}; rpm -V qubes-gui-daemon qubes-core-qrexec-dom0: [$(rpm -V qubes-gui-daemon qubes-core-qrexec-dom0)]"
    echo "RUN_EXIT=$rc"
'
echo "DONE exit=$? $(date -u +%FT%TZ)"
