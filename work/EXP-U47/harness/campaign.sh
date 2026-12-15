#!/bin/bash
# EXP-U47 campaign: three waves of eight single-core libFuzzer jobs on CPUs CPUS_FIRST..CPUS_LAST (default 24-31).
# W1 reruns EXP-U20's IDE targets with their original budgets (ide-hd 75 min, ide-cd and default-all
# 60 min) on r43f2 and main2, next to the QSTUB-02 search on master and xen-platform on r43f2.
# W2 fuzzes xen-pci-passthrough and xen-platform; W3 continues the targets that are still growing.
# Corpora start empty; no hand-written input is used as a seed.
U=${EXPU47_ROOT:-/srv/e2e/u47}
read -r -a C <<< "$(seq ${CPUS_FIRST:-24} ${CPUS_LAST:-31} | tr '\n' ' ')"
W=$U/harness/wave.sh
echo "== campaign start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) cpus=${C[*]}" >> "$U/logs/waves.log"
"$W" w1 r43f2:ide-hd:4500:${C[0]} main2:ide-hd:4500:${C[1]} r43f2:ide-cd:3600:${C[2]} main2:ide-cd:3600:${C[3]} \
        r43f2:default-all:3600:${C[4]} main2:default-all:3600:${C[5]} master:lsi-unplug:4500:${C[6]} r43f2:xenplat:4500:${C[7]}
"$W" w2 r43f2:xenpt-xhci:4500:${C[0]} r43f2:xenpt-x550:4500:${C[1]} main2:xenpt-xhci:4500:${C[2]} main2:xenpt-x550:4500:${C[3]} \
        r43f2:xenpt-x550-perm:4500:${C[4]} main2:xenplat:4500:${C[5]} master:lsi-unplug:4500:${C[6]} master:xenplat:4500:${C[7]}
"$W" w3 main2:xenpt-x550-perm:3600:${C[0]} main2:lsi-unplug:3600:${C[1]} r43f2:lsi-unplug:3600:${C[2]} r43f2:xenplat:3600:${C[3]} \
        r43f2:xenpt-x550:3600:${C[4]} main2:xenpt-x550:3600:${C[5]} master:lsi-unplug:3600:${C[6]} main2:xenplat:3600:${C[7]}
echo "== CAMPAIGN-DONE $(date -u +%FT%TZ)" >> "$U/logs/waves.log"
