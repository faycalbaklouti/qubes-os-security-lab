#!/bin/bash
# tV4-lock.sh - R2-B2's deletion window, forced: start #1's wait fails while a stand-in for start
# #2's locked part holds the kit's lock (4 s, as round 1's tests held it for 5 s) with fresh files
# in run/kitfix-2/.  Then xtf's message on ssh exit 255 after a failed reboot and after a dom0 crash.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase V4"
D1=$XENLAB_RUN/kitfix-1
D2=$XENLAB_RUN/kitfix-2
export BOOT_TIMEOUT=120
pg1=''
trap '[ -z "$pg1" ] || kill -CONT -- -"$pg1" 2> /dev/null' EXIT

# Stand-in for start #2's locked part: take the kit's lock, put new files in place, hold the lock
# for 4 s, and say whether the files were still there just before releasing it.
start2_stand_in() {
	exec 9>> "$K/run/.lock"
	flock 9
	echo "$(ts) stand-in holds the lock" > "$LOG/V4-holder.txt"
	echo start2 > "$D2/disk.qcow2"
	echo start2 > "$D2/port"
	sleep 4
	if [ -e "$D2/disk.qcow2" ]; then
		echo "$(ts) stand-in releases the lock; start #2's disk.qcow2 and port are still there" >> "$LOG/V4-holder.txt"
	else
		echo "$(ts) stand-in releases the lock; start #2's disk.qcow2 and port were deleted while it held the lock" >> "$LOG/V4-holder.txt"
	fi
}

for s in "$R1" "$NEW"; do
	v=$(label "$s")
	echo "### R2-B2, $v: start #1's wait fails while the stand-in for start #2 holds the lock"
	setsid "$s" start kitfix-2 xen44 > "$LOG/V4-${v// /-}-start1.out" 2>&1 < /dev/null &
	pg1=$!
	start1_waits() { [ -s "$D2/qemu.pid" ] && [ ! -e "/proc/$pg1/fd/9" ]; }
	poll 60 start1_waits || exit 1
	q=$(cat "$D2/qemu.pid")
	kill -STOP -- -"$pg1"
	echo "--- $(ts) start #1 stopped while it waits for ssh; killing its QEMU $q (stands in for xenlab stop)"
	kill -9 "$q"
	qemu_gone() { ! kill -0 "$q" 2> /dev/null; }
	poll 10 qemu_gone
	rm -f "$D2/qemu.pid"
	start2_stand_in &
	holder=$!
	holds() { [ -s "$LOG/V4-holder.txt" ]; }
	rm -f "$LOG/V4-holder.txt"
	poll 30 holds
	echo "--- $(ts) resuming start #1"
	kill -CONT -- -"$pg1"
	rc=0
	wait "$pg1" || rc=$?
	pg1=''
	echo "--- $(ts) start #1 exit $rc"
	wait "$holder"
	run cat "$LOG/V4-holder.txt"
	run cat "$LOG/V4-${v// /-}-start1.out"
	run bash -c "ls $D2 | grep -v '^serial'"
	run qemus kitfix-2
	run "$NEW" stop kitfix-2
done

echo "### xtf exit 255 after a reboot into a release build that panics (a record without boot_id)"
run_timed "$NEW" start kitfix-1 xen44
run "$NEW" ssh kitfix-1 "sed -i '/multiboot2 .*xen-4.22.0.gz /s/\$/ dom0_mem=8M,max:8M/' /boot/grub/grub.cfg" < /dev/null
run_timed "$NEW" reboot kitfix-1 release
run cat "$D1/boot"
for s in "$R1" "$NEW"; do
	echo "--- $(label "$s")"
	run_timed "$s" xtf kitfix-1 test-pv64-example
done
run "$NEW" stop kitfix-1

echo "### xtf exit 255 after dom0 crashed (a record with boot_id)"
run_timed "$NEW" start kitfix-2 xen44
run timeout 10 "$NEW" ssh kitfix-2 'echo c > /proc/sysrq-trigger' < /dev/null
for s in "$R1" "$NEW"; do
	echo "--- $(label "$s")"
	run_timed "$s" xtf kitfix-2 test-pv64-example
done
run "$NEW" stop kitfix-2
run qemus kitfix-1
run qemus kitfix-2
run "$NEW" list
stamp "phase V4 done"
