#!/bin/bash
# tV2-race.sh - R2-B2 on kitfix-2: a start that still waits for ssh when its VM is stopped and
# started again.  SIGSTOP holds the first start while the stop and the second start run, and
# SIGCONT lets it go on either inside the second start's locked part (early) or once the second
# start's QEMU runs (late).  The commands are the real ones; only their order is forced.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase V2"
D=$XENLAB_RUN/kitfix-2
export BOOT_TIMEOUT=120

# Print the files in kitfix-2's directory other than the serial logs.
vm_files() {
	local f
	for f in "$D"/*; do
		case ${f##*/} in serial*) ;; *) printf '%s ' "${f##*/}" ;; esac
	done
}

race() {
	local s=$1 when=$2 tag pg s2 rc1=0 rc2=0
	tag=$when-$(label "$s" | tr ' ' -)
	echo "### R2-B2, $(label "$s"), resume $when"
	echo "--- $(ts) start #1 (release) begins"
	setsid "$s" start kitfix-2 xen44 release > "$LOG/V2-$tag-start1.out" 2>&1 < /dev/null &
	pg=$!
	# Start #1 waits for ssh once its QEMU runs and it has closed the lock (fd 9).
	start1_waits() { [ -s "$D/qemu.pid" ] && [ ! -e "/proc/$pg/fd/9" ]; }
	poll 60 start1_waits || return 1
	sleep 1
	echo "--- $(ts) start #1 waits for ssh, QEMU pid $(cat "$D/qemu.pid"); stopping start #1's processes"
	kill -STOP -- -"$pg"
	run_timed "$s" stop kitfix-2
	echo "--- $(ts) start #2 (debug) begins"
	"$s" start kitfix-2 xen44 debug > "$LOG/V2-$tag-start2.out" 2>&1 < /dev/null &
	s2=$!
	if [ "$when" = early ]; then
		poll 30 test -e "$D/disk.qcow2"
	else
		poll 60 test -s "$D/qemu.pid"
	fi
	echo "--- $(ts) resuming start #1; start #2 has $(vm_files)"
	kill -CONT -- -"$pg"
	wait "$pg" || rc1=$?
	echo "--- $(ts) start #1 exit $rc1"
	wait "$s2" || rc2=$?
	echo "--- $(ts) start #2 exit $rc2"
	run cat "$LOG/V2-$tag-start1.out" "$LOG/V2-$tag-start2.out"
	run ls "$D"
	run qemus kitfix-2
	run "$NEW" list --running
	[ ! -f "$D/boot" ] || run cat "$D/boot"
	[ ! -f "$D/qemu.pid" ] || run "$NEW" ssh kitfix-2 'xl dmesg | grep -m1 "Xen version" | grep -o "debug=."' < /dev/null
	run "$NEW" stop kitfix-2
	if pgrep -f "^qemu-system-x86_64 -name xenlab-kitfix-2," > /dev/null; then
		echo "--- a kitfix-2 QEMU is left that no qemu.pid names: $(qemus kitfix-2); killing it"
		pkill -f "^qemu-system-x86_64 -name xenlab-kitfix-2,"
		sleep 2
		run qemus kitfix-2
	fi
}

for when in early late; do
	for s in "$R1" "$NEW"; do
		race "$s" "$when"
	done
done
stamp "phase V2 done"
