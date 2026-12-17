#!/bin/bash
B=/root/e2e/EXP-U69/bm
BOOT=$(cat /proc/sys/kernel/random/boot_id)
echo "$(date -u +%FT%TZ) EXP-U69 START: throwaway qubes e2e-exp-u69-bn (net qube, no uplink) and e2e-exp-u69-ba/-bb1/-bb2 (fedora-44-xfce); test-only xen-netback builds are loaded only inside the throwaway net qube; no dom0 file, package or pref of other qubes changed (boot_id $BOOT)" >> /root/e2e/SWAP.log
for spec in "bm-arm1-widen300 widen 300 30 25" "bm-arm2-fixwiden300 fixwiden 300 30 25" "bm-arm3-widen300-again widen 300 30 25"; do
	set -- $spec
	echo "=== $(date -u +%FT%TZ) start $1"
	bash $B/bm-arm.sh $1 $2 $3 $4 $5 > $B/logs/$1.out 2>&1
	tail -12 $B/logs/$1.out
done
for q in e2e-exp-u69-ba e2e-exp-u69-bb1 e2e-exp-u69-bb2 e2e-exp-u69-bn; do
	qvm-shutdown --wait --timeout 60 $q 2>/dev/null || qvm-kill $q 2>/dev/null
	qvm-remove -f $q 2>/dev/null
done
LEFT=$(qvm-ls --raw-data --fields NAME | grep -c e2e-exp-u69)
echo "$(date -u +%FT%TZ) EXP-U69 END: throwaway qubes e2e-exp-u69-bn/-ba/-bb1/-bb2 removed ($LEFT left), no dom0 file, package or pref of other qubes changed (boot_id $BOOT)" >> /root/e2e/SWAP.log
echo "ALL_BM_DONE left=$LEFT"
