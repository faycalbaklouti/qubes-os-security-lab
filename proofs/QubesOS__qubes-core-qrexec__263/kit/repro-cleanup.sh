#!/bin/bash
# Rerun kit, step 3 of 3: remove the kit's policy file and qubes.
P=${P:-rvtest}
rm -f "/etc/qubes/policy.d/29-$P.policy"
for r in vault drop work; do qvm-remove -f "$P-$r-remote"; done
for q in work relay vault drop; do qvm-kill "$P-$q" 2> /dev/null; done
for q in work relay vault drop; do
    for _ in $(seq 1 60); do
        qvm-check -q --running "$P-$q" 2> /dev/null || break
        sleep 1
    done
    qvm-remove -f "$P-$q"
done
qvm-ls --raw-data --fields NAME | grep "^$P-" || echo "cleanup done: no $P-* qubes left"
