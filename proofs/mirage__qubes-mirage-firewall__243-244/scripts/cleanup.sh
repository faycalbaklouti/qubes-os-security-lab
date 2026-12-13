#!/bin/bash
qvm-shutdown --wait --force e2e-mv2t-cli e2e-mv2t-cli2 e2e-mv2t-gw 2>/dev/null
qvm-shutdown --wait --force e2e-mv2t-fw e2e-mv2t-fw2 e2e-mv2t-net 2>/dev/null
for vm in e2e-mv2t-cli e2e-mv2t-cli2 e2e-mv2t-gw e2e-mv2t-fw e2e-mv2t-fw2 e2e-mv2t-net; do qvm-remove -f $vm; done
for k in main pr243 pr244 base comb; do rm -rf /var/lib/qubes/vm-kernels/e2e-mv2t-$k; done
qvm-ls --raw-list | grep e2e-mv2t || echo "no e2e-mv2t qubes left"
ls -d /var/lib/qubes/vm-kernels/e2e-mv2t-* 2>/dev/null || echo "no e2e-mv2t kernel dirs left"
