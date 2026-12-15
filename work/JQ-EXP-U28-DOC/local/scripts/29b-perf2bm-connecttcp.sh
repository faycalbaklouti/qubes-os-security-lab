#!/bin/bash
# Second run of the ConnectTCP check only, under the host's shared lock (no dom0 package is changed).
R=/root/e2e/doc-run
exec 9>>/root/e2e/LOCK
echo "waiting for /root/e2e/LOCK since $(date -u +%FT%TZ)"
flock -w 5400 9 || { echo "lock not acquired within 90 minutes"; exit 3; }
echo "lock acquired $(date -u +%FT%TZ)"
echo "$(date -u +%FT%TZ) qubes-doc ConnectTCP check START (lock only, no package swap): throwaway qubes untrusted, mytcp-service, mytcp-service-bis; policy file 30-user-networking.policy" >> /root/e2e/SWAP.log
bash $R/30-connecttcp.sh > $R/30-connecttcp-run2.txt 2>&1
echo "connecttcp exit $? $(date -u +%FT%TZ)"
left=$(for q in untrusted mytcp-service mytcp-service-bis; do qvm-check -q $q 2>/dev/null && echo -n "$q "; done)
echo "$(date -u +%FT%TZ) qubes-doc ConnectTCP check END: qubes left: ${left:-none}; policy file left: $([ -e /etc/qubes/policy.d/30-user-networking.policy ] && echo yes || echo no)" >> /root/e2e/SWAP.log
echo "[[PERF2BM-RUN2-END $(date -u +%FT%TZ)]]"
