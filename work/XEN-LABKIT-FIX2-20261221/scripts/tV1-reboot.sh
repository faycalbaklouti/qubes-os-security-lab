#!/bin/bash
# tV1-reboot.sh - on kitfix-1: a reboot into a build that panics while booting (R2-B1, R2-N4),
# then a reset while a reboot boots, each through round 1's script and through this round's.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase V1"
D=$XENLAB_RUN/kitfix-1

# Give dom0 too little memory in the release entry of kitfix-1's GRUB menu, so Xen release panics while booting.
break_release() {
	"$NEW" ssh kitfix-1 "sed -i '/multiboot2 .*xen-4.22.0.gz /s/\$/ dom0_mem=8M,max:8M/' /boot/grub/grub.cfg &&
		grep -n multiboot2 /boot/grub/grub.cfg | cut -c1-60,190-" < /dev/null
}

for s in "$R1" "$NEW"; do
	v=$(label "$s")
	echo "### R2-B1 and R2-N4, $v: start (release), reboot into debug, then a reboot into the broken release build"
	run_timed "$s" start kitfix-1 xen44
	run_timed "$s" reboot kitfix-1 debug
	run cat "$D/boot"
	run break_release
	echo "--- $(ts) reboot into release"
	run_timed "$s" reboot kitfix-1 release
	echo "--- $(ts) state after the failed reboot"
	run cat "$D/boot"
	run "$s" list --running
	tag=${v// /-}
	"$s" dmesg kitfix-1 > "$LOG/V1-dmesg-$tag.txt" 2> "$LOG/V1-dmesg-$tag.err" < /dev/null
	echo "[$v dmesg: exit $?; stderr: $(tr '\n' ' ' < "$LOG/V1-dmesg-$tag.err")]"
	run grep -n -E '^--- |^boot_id=|^build=|^serial_size=|Panic on CPU|allocation is too small|Loading Xen' "$LOG/V1-dmesg-$tag.txt"
	if [ "$s" = "$NEW" ]; then
		echo "--- rollback check: round 1's list and dmesg on the record this round wrote"
		run "$R1" list --running
		"$R1" dmesg kitfix-1 > "$LOG/V1-dmesg-rollback.txt" 2> "$LOG/V1-dmesg-rollback.err" < /dev/null
		echo "[round 1 dmesg: exit $?; stderr: $(tr '\n' ' ' < "$LOG/V1-dmesg-rollback.err")]"
	fi
	run "$s" stop kitfix-1
done

for s in "$R1" "$NEW"; do
	v=$(label "$s")
	echo "### A reset while a reboot boots, $v: QMP system_reset once GRUB has loaded the debug build"
	run_timed "$s" start kitfix-1 xen44
	from=$(stat -c %s "$D/serial.log")
	(
		t0=$SECONDS
		"$s" reboot kitfix-1 debug > "$LOG/V1-reset-${v// /-}.out" 2>&1 < /dev/null
		echo "[reboot exit $? after $((SECONDS - t0)) s, at $(ts)]" >> "$LOG/V1-reset-${v// /-}.out"
	) &
	t0=$SECONDS
	until tail -c +$((from + 1)) "$D/serial.log" | tr -d '\r' | grep -q '^Loading Xen 4.22.0 debug'; do
		[ $((SECONDS - t0)) -lt 120 ] || { echo "no debug load after 120 s"; break; }
		sleep 0.2
	done
	echo "--- $(ts) GRUB loaded the debug build; resetting the VM"
	printf '{"execute":"qmp_capabilities"}\n{"execute":"system_reset"}\n' | socat -t 2 - "UNIX-CONNECT:$D/qmp.sock"
	echo
	wait
	run cat "$LOG/V1-reset-${v// /-}.out"
	run bash -c "tail -c +$((from + 1)) $D/serial.log | tr -d '\r' | grep -a -n '^Loading Xen'"
	run wait_ssh kitfix-1 180
	run "$NEW" ssh kitfix-1 'xl dmesg | grep -m1 "Xen version" | grep -o "debug=."' < /dev/null
	run cat "$D/boot"
	run "$s" list --running
	run "$s" stop kitfix-1
done
run qemus kitfix-1
stamp "phase V1 done"
