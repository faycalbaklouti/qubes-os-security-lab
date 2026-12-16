#!/bin/bash
# all.sh: setup, run and cleanup of the PR 365 live test under /root/e2e/LOCK and LOCK.display
D=/root/e2e/RV3DLM365
note(){ echo "$(date -u +%FT%TZ) RESUBMIT-V3-desktop-linux-manager NOTE $*" >> /root/e2e/SWAP.log; }
echo "LOCKED $(date -u +%FT%TZ)"
bash $D/setup.sh || { echo SETUP-FAILED; }
bash $D/run.sh; echo "RUN-EXIT $?"
for v in e2e-rv3dlm-a e2e-rv3dlm-b e2e-rv3dlm-tpl; do qvm-shutdown --wait $v 2>/dev/null; done
qvm-remove -f e2e-rv3dlm-a e2e-rv3dlm-b; qvm-remove -f e2e-rv3dlm-tpl
echo "left: $(qvm-ls --raw-list | grep -c '^e2e-rv3dlm')"
note "END: throwaway qubes e2e-rv3dlm-tpl, e2e-rv3dlm-a, e2e-rv3dlm-b removed ($(qvm-ls --raw-list | grep -c '^e2e-rv3dlm') left); packages as listed in the SWAP END line (KSM run=$(cat /sys/kernel/mm/ksm/run))"
echo "ALL-DONE $(date -u +%FT%TZ)"
