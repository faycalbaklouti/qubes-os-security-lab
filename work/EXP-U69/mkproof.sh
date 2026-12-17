#!/bin/bash
set -euo pipefail
R=/srv/qubes-lab/runs/completion-20261212/EXP-U69
P=$R/proof-for-publish/torvalds__linux__xen-netback-zerocopy-teardown
SRC=$R/finding-01/poc
rm -rf $P
mkdir -p $P/harness $P/logs/bare-metal-context $P/logs/lab $P/logs/bare-metal
map() {
	sed -e 's#/srv/qubes-lab/runs/completion-20261212/EXP-U69#/srv/results#g' -e 's#/srv/e2e/EXP-U69#/srv/lab#g' \
	    -e 's#/root/e2e/EXP-U69#/root/test#g' -e 's/EXP-U69/lab/g' \
	    -e 's/e2e-exp-u69-bb1/receiver1/g' -e 's/e2e-exp-u69-bb2/receiver2/g' \
	    -e 's/e2e-exp-u69-bn/net-qube/g' -e 's/e2e-exp-u69-ba/sender/g' \
	    -e 's/e2e-exp-u69-net/net-qube/g' -e 's/e2e-exp-u69-b1/receiver1/g' -e 's/e2e-exp-u69-b2/receiver2/g' \
	    -e 's/e2e-exp-u69-a/sender/g' -e 's/e2e-exp-u69-b/receiver/g' -e 's/e2e-exp-u69/test/g' \
	    -e 's/exp-u69-dom0/lab-dom0/g' -e 's/\x1b\][^\\]*\\//g' -e 's/\x1b\[[0-9;?]*[a-zA-Z]//g' \
	    -e '/3008;start=/d'
}
cp $SRC/harness/test-widen.patch $SRC/harness/test-fix-widen.patch $SRC/harness/fix.patch $P/harness/
for f in udpburst.c guest-init.sh zc-race.sh run-lab.sh vm-start.sh mkvm.sh dom0-init.sh vif-u69 kbuild-in.sh; do map < $SRC/harness/$f > $P/harness/$f; done
for f in bm-arm.sh storm.sh udp_burst.py; do map < $SRC/bare-metal/bm/$f > $P/harness/bare-metal-$f; done
for f in ctx-test2.sh udp_send.py udp_recv.py; do map < $SRC/bare-metal/$f > $P/harness/bare-metal-$f; done
map < $SRC/bare-metal/logs/ctx-test.log | sed -n '/15:01:36/,$p' > $P/logs/bare-metal-context/context-run.log
for ph in local fwd-default fwd-allowed; do
	T=$SRC/bare-metal/logs/trace-$ph.txt
	{
		echo "# phase $ph: events $(grep -c 'exp_u69_zc:' $T), softirq $(grep 'exp_u69_zc:' $T | awk '{print $3}' | grep -c '^..s'), task $(grep 'exp_u69_zc:' $T | awk '{print $3}' | grep -vc '^..[sHh]')"
		echo "# context by task name and irq flags:"
		grep 'exp_u69_zc:' $T | awk '{print $1, $3}' | sed -E 's/-[0-9]+ / /' | sort | uniq -c | sort -rn
		echo "# first 400 lines of the trace buffer:"
		head -400 $T
	} | map > $P/logs/bare-metal-context/trace-$ph-summary.txt
done
for a in arm0-stock arm1-widen300 arm2-fixwiden300 arm3-widen300-again arm4-fix; do
	mkdir -p $P/logs/lab/$a
	for f in run.log dmesg.txt console-a.log console-b1.log console-b2.log serial.log; do
		[ -f $SRC/logs/$a/$f ] && map < $SRC/logs/$a/$f > $P/logs/lab/$a/$f
	done
	[ -f $P/logs/lab/$a/console-a.log ] && mv $P/logs/lab/$a/console-a.log $P/logs/lab/$a/console-sender.log
	[ -f $P/logs/lab/$a/console-b1.log ] && mv $P/logs/lab/$a/console-b1.log $P/logs/lab/$a/console-receiver1.log
	[ -f $P/logs/lab/$a/console-b2.log ] && mv $P/logs/lab/$a/console-b2.log $P/logs/lab/$a/console-receiver2.log
	grep -o 'L0_boot_id=[^ ]* L0_ksm_run=[^ ]* qemu=.*' $SRC/logs/$a/l0.txt > $P/logs/lab/$a/kvm-host.txt || true
done
mkdir -p $P/logs/lab/widen10ms-partial
for f in run.log dmesg.txt counters-at-stop.txt NOTE.txt; do map < $SRC/logs/arm1a-widen10ms-partial/$f > $P/logs/lab/widen10ms-partial/$f; done
for a in bm-arm1-widen300 bm-arm2-fixwiden300 bm-arm3-widen300-again; do
	mkdir -p $P/logs/bare-metal/$a
	for f in run.log console-net.log storm-a.txt dmesg-net.txt; do
		[ -f $SRC/bare-metal/bm/logs/$a/$f ] && map < $SRC/bare-metal/bm/logs/$a/$f > $P/logs/bare-metal/$a/$f
	done
	[ -f $P/logs/bare-metal/$a/storm-a.txt ] && mv $P/logs/bare-metal/$a/storm-a.txt $P/logs/bare-metal/$a/storm-sender.txt
done
cd $P
echo "--- leftover lab names, host names or AWS identifiers:"
grep -rIlE 'e2e-exp-u69|perf2bm|perf3bm|aws[0-9]?\b|ip-10-77|i-0[0-9a-f]{8}|EXP-U69' . || echo none
echo "--- ignored by the tracker:"
for f in $(find . -type f | sed 's#^\./##'); do git -C /srv/qubes-lab/tracker check-ignore -v "proofs/torvalds__linux__xen-netback-zerocopy-teardown/$f" || true; done
du -sh $P; find $P -type f | wc -l
