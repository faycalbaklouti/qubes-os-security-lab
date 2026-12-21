#!/bin/bash
# tE-compat.sh - the final bin/xenlab: boot crash, crash during xtf, a VM the original started, stop during start.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase E"
run sha256sum "$NEW"
qemu_of() {
	pgrep -fa "^qemu-system-x86_64 -name xenlab-$1," || echo "no QEMU for $1"
}

echo "### B4 after: the new start stops waiting when Xen panics while booting (XEN_ARGS=dom0_mem=8M,max:8M)"
run_timed env XEN_ARGS='dom0_mem=8M,max:8M' BOOT_TIMEOUT=120 "$NEW" start kitfix-2 xen44
run "$NEW" list --running
"$NEW" dmesg kitfix-2 > "$LOG/E-dmesg-bootcrash.txt" 2> "$LOG/E-dmesg-bootcrash.err" < /dev/null
echo "[new dmesg: exit $?; stderr: $(tr '\n' ' ' < "$LOG/E-dmesg-bootcrash.err"); $(wc -l < "$LOG/E-dmesg-bootcrash.txt") lines]"
run grep -n -E '^--- |Panic on CPU|Hardware Dom0 crashed|Manual reset' "$LOG/E-dmesg-bootcrash.txt"
run "$NEW" stop kitfix-2

echo "### Compatibility on the final script: kitfix-1 started by the original script"
run_timed "$OLD" start kitfix-1 xen44
run ls "$F/run/kitfix-1"
run "$NEW" list --running
run "$NEW" ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id' < /dev/null
run "$NEW" xtf kitfix-1 test-hvm64-example
"$NEW" dmesg kitfix-1 > "$LOG/E-dmesg-orig-vm.txt" 2> "$LOG/E-dmesg-orig-vm.err" < /dev/null
echo "[new dmesg: exit $?; stderr: '$(cat "$LOG/E-dmesg-orig-vm.err")'; $(wc -l < "$LOG/E-dmesg-orig-vm.txt") lines]"
run grep -n -E '^--- ' "$LOG/E-dmesg-orig-vm.txt"
echo "--- B4 on the final script: xl dmesg hangs in dom0"
run "$NEW" ssh kitfix-1 'p=$(command -v xl) && mv "$p" "$p.real" && printf "#!/bin/sh\nexec sleep 3600\n" > "$p" && chmod 755 "$p" && echo "replaced $p"' < /dev/null
t0=$SECONDS
"$NEW" dmesg kitfix-1 > "$LOG/E-dmesg-hang.txt" 2> "$LOG/E-dmesg-hang.err" < /dev/null
echo "[new dmesg: exit $? after $((SECONDS - t0)) s; stderr: $(cat "$LOG/E-dmesg-hang.err")]"
run grep -n -E '^--- ' "$LOG/E-dmesg-hang.txt"
run "$NEW" ssh kitfix-1 'p=$(command -v xl.real) && mv "$p" "${p%.real}"; pkill -f "^sleep 3600$"; xl info xen_version' < /dev/null

echo "### B4 after: dom0 crashes while xenlab xtf runs all functional tests on kitfix-2 (xen44, started by the new script)"
run_timed "$NEW" start kitfix-2 xen44
(
	t0=$SECONDS
	"$NEW" xtf kitfix-2 functional > "$LOG/E-crash-xtf.txt" 2>&1 < /dev/null
	echo "[new xtf: exit $? after $((SECONDS - t0)) s]" > "$LOG/E-crash-xtf.rc"
) &
sleep 8
echo "crash at $(date -u +%T)"
run timeout 10 "$NEW" ssh kitfix-2 'echo c > /proc/sysrq-trigger' < /dev/null
wait
run cat "$LOG/E-crash-xtf.rc"
run tail -n 4 "$LOG/E-crash-xtf.txt"
echo "--- the next xtf on the crashed VM"
run_timed "$NEW" xtf kitfix-2 test-pv64-example
"$NEW" dmesg kitfix-2 > "$LOG/E-crash-dmesg.txt" 2> "$LOG/E-crash-dmesg.err" < /dev/null
echo "[new dmesg: exit $?; stderr: $(tr '\n' ' ' < "$LOG/E-crash-dmesg.err"); $(wc -l < "$LOG/E-crash-dmesg.txt") lines]"
run grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed|Loading Xen' "$LOG/E-crash-dmesg.txt"
echo "--- does the VM reset? GRUB's Loading Xen lines in serial.log over the next 120 s"
for _ in 1 2 3 4; do
	sleep 30
	echo "$(date -u +%T): $(tr -d '\r' < "$F/run/kitfix-2/serial.log" | grep -ac 'Loading Xen ') boots in serial.log"
done
run "$NEW" xtf kitfix-2 test-pv64-example
"$NEW" dmesg kitfix-2 > "$LOG/E-crash-dmesg-later.txt" 2> "$LOG/E-crash-dmesg-later.err" < /dev/null
echo "[new dmesg 2 min later: exit $?; stderr: $(tr '\n' ' ' < "$LOG/E-crash-dmesg-later.err"); $(wc -l < "$LOG/E-crash-dmesg-later.txt") lines]"
run grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed|Loading Xen' "$LOG/E-crash-dmesg-later.txt"
run "$NEW" stop kitfix-2

echo "### Compatibility on the final script: stop kitfix-1, which the original started"
run "$NEW" stop kitfix-1
run ls "$F/run/kitfix-1"

echo "### B2 after: a stop during another start's locked part, with times"
echo "start begins $(date -u +%T.%N)"
(
	"$NEW" start kitfix-1 xen44 > "$LOG/E-start-vs-stop.out" 2>&1 < /dev/null
	echo "[start exit $? at $(date -u +%T.%N)]" >> "$LOG/E-start-vs-stop.out"
) &
sleep 1
echo "stop begins $(date -u +%T.%N)"
run_timed "$NEW" stop kitfix-1
echo "stop ends $(date -u +%T.%N)"
run qemu_of kitfix-1
wait
run cat "$LOG/E-start-vs-stop.out"
run qemu_of kitfix-1
run ls "$F/run/kitfix-1"

echo "### End state"
run qemu_of kitfix-1
run qemu_of kitfix-2
run "$NEW" list
stamp "phase E done"
