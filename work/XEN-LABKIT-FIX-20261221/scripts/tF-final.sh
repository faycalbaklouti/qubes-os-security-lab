#!/bin/bash
# tF-final.sh - the last bin/xenlab (crash_after with the panic's reason): a Xen panic while booting, live.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase F"
run sha256sum "$NEW"
echo "### B2: a running VM without a port file (as when a stop removed it) while the new script starts kitfix-1"
mkdir -p "$F/run/kitfix-fake"
python3 -c 'import time; time.sleep(600)' xenlab-kitfix-fake,process=xenlab-kitfix-fake &
fake=$!
echo "$fake" > "$F/run/kitfix-fake/qemu.pid"
run "$NEW" list
echo "### B4: the start stops waiting when Xen panics while booting, and names the reason"
run_timed env XEN_ARGS='dom0_mem=8M,max:8M' BOOT_TIMEOUT=120 "$NEW" start kitfix-1 xen44
kill "$fake"
rm -rf "$F/run/kitfix-fake"
"$NEW" dmesg kitfix-1 > "$LOG/F-dmesg-bootcrash.txt" 2> "$LOG/F-dmesg-bootcrash.err" < /dev/null
echo "[new dmesg: exit $?; stderr: $(tr '\n' ' ' < "$LOG/F-dmesg-bootcrash.err"); $(wc -l < "$LOG/F-dmesg-bootcrash.txt") lines]"
run grep -n -E '^--- |Panic on CPU|allocation is too small|Manual reset' "$LOG/F-dmesg-bootcrash.txt"
run "$NEW" stop kitfix-1

echo "### B4: with ICH9-LPC.noreboot=true, a VM whose dom0 crashed stays halted"
run_timed "$NEW" start kitfix-2 xen44
run bash -c "tr '\0' '\n' < /proc/\$(cat $F/run/kitfix-2/qemu.pid)/cmdline | grep -n -E 'noreboot|^q35'"
run "$NEW" ssh kitfix-2 'w=/sys/class/watchdog/watchdog0; echo "identity=$(cat $w/identity) state=$(cat $w/state) timeout=$(cat $w/timeout) timeleft=$(cat $w/timeleft 2>&1)"; sleep 3; echo "timeleft 3 s later: $(cat $w/timeleft 2>&1)"' < /dev/null
run_timed "$NEW" reboot kitfix-2
boots=$(tr -d '\r' < "$F/run/kitfix-2/serial.log" | grep -ac 'Loading Xen ')
echo "crash at $(date -u +%T); serial.log has $boots boots"
run timeout 10 "$NEW" ssh kitfix-2 'echo c > /proc/sysrq-trigger' < /dev/null
run_timed "$NEW" xtf kitfix-2 test-pv64-example
for _ in 1 2 3 4 5; do
	sleep 30
	echo "$(date -u +%T): $(tr -d '\r' < "$F/run/kitfix-2/serial.log" | grep -ac 'Loading Xen ') boots in serial.log"
done
"$NEW" dmesg kitfix-2 > "$LOG/F-dmesg-crash-noreboot.txt" 2> "$LOG/F-dmesg-crash-noreboot.err" < /dev/null
echo "[new dmesg 150 s after the crash: exit $?; stderr: $(tr '\n' ' ' < "$LOG/F-dmesg-crash-noreboot.err"); $(wc -l < "$LOG/F-dmesg-crash-noreboot.txt") lines]"
run bash -c "grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed|Loading Xen' $LOG/F-dmesg-crash-noreboot.txt; tail -n 2 $LOG/F-dmesg-crash-noreboot.txt"
run "$NEW" stop kitfix-2
run bash -c "pgrep -fa '^qemu-system-x86_64 -name xenlab-kitfix' || echo 'no kitfix QEMU left'"
run "$NEW" list
stamp "phase F done"
