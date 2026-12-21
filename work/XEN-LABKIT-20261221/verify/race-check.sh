#!/bin/bash
# race-check.sh - XTF console mode against logfile mode on cold caches, through xenlab xtf.
set -u
for spec in "race44 xen44" "race43 xen43"; do
	set -- $spec
	xenlab start "$1" "$2" > /dev/null || exit 1
done
for n in race44 race43; do
	for mode in console logfile; do
		ok=0 fail=0
		for _ in $(seq 1 12); do
			xenlab ssh "$n" 'sync; echo 3 > /proc/sys/vm/drop_caches' < /dev/null
			if out=$(xenlab xtf "$n" test-pv64-example --results-mode=$mode < /dev/null 2>&1); then
				ok=$((ok + 1))
			else
				fail=$((fail + 1))
				grep -E "Could not|Error" <<< "$out" | head -2
			fi
		done
		echo "$n $mode mode, 12 cold-cache runs of test-pv64-example: ok=$ok fail=$fail"
	done
done
for n in race44 race43; do
	xenlab stop "$n"
done
