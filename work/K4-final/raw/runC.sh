#!/bin/bash
# K4 run C (fixed package): the -t 30 key is loaded at boot and expires. Same four keys as runs A/B; vault rebooted; client checks right away and 40 s later.
. /root/e2e/K4/lib.sh
{
hdr "runC"
waitq; timeout 300 qvm-start $V
vrun $V 'rm -rf ~/.ssh/identities.d/work ~/.ssh/known_hosts /tmp/dummy-key*' && vrun $V 'sh -s' < $D/v-prep.sh >/dev/null && echo "keys regenerated (four keys, three with option files)"
waitq; timeout 200 qvm-shutdown --wait $V
waitq; timeout 300 qvm-start $C; timeout 300 qvm-start $V
echo; echo "### C1. FIXED: vault just booted, keys loaded by the service at boot"
vault_state $V
vrun $C 'sh -s' < $D/c-obs.sh
sleep 40
echo; echo "### C2. FIXED: 40 s later"
vault_state $V
vrun $C 'sh -s' < $D/c-obs.sh
hdr "runC done"
} 2>&1 | tee $D/runC-fixed-boot-lifetime.log
