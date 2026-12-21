#!/bin/bash
# tV2b-delete.sh - R2-B2 as the review describes it: start #1's wait for ssh fails while start #2
# of the same name is in its locked part, with its QEMU started but no qemu.pid yet.  SIGSTOP
# holds start #2 there (it holds the kit's lock then, for a few seconds) until start #1 has
# either exited or blocked on the lock.  The EXIT trap resumes everything, so the lock can't
# stay held.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase V2b"
D=$XENLAB_RUN/kitfix-2
export BOOT_TIMEOUT=60
pg1='' pg2=''
resume_all() {
	local g
	for g in $pg1 $pg2; do
		kill -CONT -- -"$g" 2> /dev/null
	done
}
trap resume_all EXIT

vm_files() {
	local f
	for f in "$D"/*; do
		case ${f##*/} in serial*) ;; *) printf '%s ' "${f##*/}" ;; esac
	done
}

delete_race() {
	local s=$1 tag rc1=0 rc2=0 t0 old
	tag=$(label "$s" | tr ' ' -)
	echo "### R2-B2, $(label "$s"): start #1's wait fails while start #2's QEMU starts"
	echo "--- $(ts) start #1 (release) begins"
	setsid "$s" start kitfix-2 xen44 release > "$LOG/V2b-$tag-start1.out" 2>&1 < /dev/null &
	pg1=$!
	start1_waits() { [ -s "$D/qemu.pid" ] && [ ! -e "/proc/$pg1/fd/9" ]; }
	poll 60 start1_waits || return 1
	old=$(cat "$D/qemu.pid")
	echo "--- $(ts) start #1 waits for ssh, QEMU pid $old; stopping start #1"
	kill -STOP -- -"$pg1"
	run_timed "$s" stop kitfix-2
	echo "--- $(ts) start #2 (debug) begins"
	setsid "$s" start kitfix-2 xen44 debug > "$LOG/V2b-$tag-start2.out" 2>&1 < /dev/null &
	pg2=$!
	qemu2_starts() { [ ! -e "$D/qemu.pid" ] && pgrep -f "^qemu-system-x86_64 -name xenlab-kitfix-2," > /dev/null; }
	poll 30 qemu2_starts
	kill -STOP -- -"$pg2"
	t0=$SECONDS
	echo "--- $(ts) start #2 stopped in its locked part, holding the lock; QEMU $(qemus kitfix-2); start #2 has $(vm_files)"
	kill -CONT -- -"$pg1"
	start1_done() { ! kill -0 "$pg1" 2> /dev/null || [ -e "/proc/$pg1/fd/9" ]; }
	poll 8 start1_done
	if kill -0 "$pg1" 2> /dev/null; then
		echo "--- $(ts) start #1 runs and waits for the lock (fd 9 open); start #2 has $(vm_files)"
	else
		wait "$pg1" || rc1=$?
		echo "--- $(ts) start #1 exit $rc1 while start #2 held the lock; start #2 has $(vm_files)"
	fi
	kill -CONT -- -"$pg2"
	echo "--- $(ts) start #2 resumed after holding the lock stopped for $((SECONDS - t0)) s"
	wait "$pg2" || rc2=$?
	echo "--- $(ts) start #2 exit $rc2"
	if kill -0 "$pg1" 2> /dev/null; then
		wait "$pg1" || rc1=$?
		echo "--- $(ts) start #1 exit $rc1"
	fi
	pg1='' pg2=''
	run cat "$LOG/V2b-$tag-start1.out" "$LOG/V2b-$tag-start2.out"
	run vm_files
	run qemus kitfix-2
	run "$NEW" list --running
	[ ! -f "$D/port" ] || run "$NEW" ssh kitfix-2 'xl dmesg | grep -m1 "Xen version" | grep -o "debug=."' < /dev/null
	run "$NEW" stop kitfix-2
	if pgrep -f "^qemu-system-x86_64 -name xenlab-kitfix-2," > /dev/null; then
		echo "--- a kitfix-2 QEMU is left that xenlab stop didn't find: $(qemus kitfix-2); killing it"
		pkill -f "^qemu-system-x86_64 -name xenlab-kitfix-2,"
		qemu2_gone() { ! pgrep -f "^qemu-system-x86_64 -name xenlab-kitfix-2," > /dev/null; }
		poll 20 qemu2_gone
		run qemus kitfix-2
	fi
}

for s in "$R1" "$NEW"; do
	delete_race "$s"
done
stamp "phase V2b done"
