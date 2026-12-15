#!/bin/bash
R=/root/e2e/rcdoc
export WORKDIR=$R TEMPLATE=fedora-44-xfce
export CLIENT=e2e-rcdoc-untrusted SVC=e2e-rcdoc-mytcp-service BIS=e2e-rcdoc-mytcp-service-bis POLFILE=29-e2e-rcdoc.policy
exec 9>>/root/e2e/LOCK
echo "waiting for /root/e2e/LOCK since $(date -u +%FT%TZ)"
flock -w 5400 9 || { echo "lock not acquired within 90 minutes"; echo "[[RCDOC-END no-lock]]"; exit 3; }
echo "lock acquired $(date -u +%FT%TZ)"
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-doc START (lock only, no package swap): throwaway qubes e2e-rcdoc-* (qubes.ConnectTCP examples), own policy file 29-e2e-rcdoc.policy" >> /root/e2e/SWAP.log
bash $R/connecttcp.sh > $R/connecttcp.txt 2>&1
echo "connecttcp exit $? $(date -u +%FT%TZ)"
left=$(qvm-ls --raw-data --fields NAME 2>/dev/null | grep '^e2e-rcdoc-' | tr '\n' ' ')
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-doc END: qubes left: ${left:-none}; policy file left: $([ -e /etc/qubes/policy.d/29-e2e-rcdoc.policy ] && echo yes || echo no)" >> /root/e2e/SWAP.log
echo "[[RCDOC-END $(date -u +%FT%TZ)]]"
