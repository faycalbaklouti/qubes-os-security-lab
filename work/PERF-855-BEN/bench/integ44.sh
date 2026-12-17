#!/bin/bash
# PERF-855-BEN, R4.4 lab p855: integration tests of one arm, with the arm's source tree on PYTHONPATH and qubesd stopped.
# usage: integ44.sh <arm> <test> [<test>...]   (tree: /root/p855/trees/<arm>)
set -u
D=/root/p855
ARM=$1; shift
TREE=$D/trees/$ARM
LOG=$D/results/integ-$ARM.log
BOOT=$(cat /proc/sys/kernel/random/boot_id)
echo "$(date -u +%FT%TZ) INTEG $ARM start: $* (tree $(cat $TREE/SOURCE_COMMIT), QUBES_TEST_PCIDEV=${QUBES_TEST_PCIDEV:-unset}, boot_id $BOOT)" | tee -a $D/SWAP.log
systemctl stop qubesd
(cd / && PYTHONPATH=$TREE timeout 5400 python3 -m qubes.tests.run -v "$@" > "$LOG" 2>&1; echo "integ exit=$?" >> "$LOG")
systemctl start qubesd
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
grep -E ' \.\.\. |^Ran |^OK|^FAILED|integ exit' "$LOG" | tail -25
echo "test qubes left: $(qvm-ls --raw-list | grep -c '^test-')"
echo "$(date -u +%FT%TZ) INTEG $ARM end (boot_id $BOOT)" | tee -a $D/SWAP.log
