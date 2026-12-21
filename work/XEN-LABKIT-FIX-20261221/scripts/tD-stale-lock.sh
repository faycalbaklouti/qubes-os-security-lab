#!/bin/bash
# tD-stale-lock.sh - B1 (a dead VM's port file), B2 (stop and the lock), B4 (Xen panics while booting).
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase D"
run "$NEW" list
P1=$(cat "$F/run/kitfix-1/port")
echo "kitfix-1's QEMU is gone; its port file still says $P1, where pid '$(port_owner "$P1")' listens now"
echo

echo "### B1: kitfix-2 starts; free_port hands out the lowest free port"
run_timed "$NEW" start kitfix-2 xen43
echo "--- rollback compatibility: the original script's list and ssh on a VM that the new script started"
run "$OLD" list
run "$OLD" ssh kitfix-2 'xl info xen_version' < /dev/null
P2=$(cat "$F/run/kitfix-2/port")
if [ "$P2" != "$P1" ]; then
	echo "kitfix-2 got $P2, not kitfix-1's old $P1 (lane VMs hold other ports); writing $P2 into kitfix-1's port file to stand for that reuse"
	echo "$P2" > "$F/run/kitfix-1/port"
fi
owner=$(port_owner "$P2")
echo "port $P2: listener pid $owner, kitfix-2's QEMU pid $(cat "$F/run/kitfix-2/qemu.pid"), kitfix-2's boot_id $(sed -n 's/^boot_id=//p' "$F/run/kitfix-2/boot")"
echo
if [ "$owner" = "$(cat "$F/run/kitfix-2/qemu.pid")" ]; then
	echo "### B1 before: the original sends kitfix-1's commands to kitfix-2"
	run "$OLD" ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id; xl info xen_version' < /dev/null
else
	echo "port $P2 is not kitfix-2's; the original's commands are skipped"
fi
echo "### B1 after: the new script refuses every command that would use the port"
run "$NEW" ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id' < /dev/null
run "$NEW" xtf kitfix-1 test-pv64-example
run "$NEW" copy kitfix-1 /etc/hostname /root/
run "$NEW" reboot kitfix-1
run "$NEW" console kitfix-1
"$NEW" dmesg kitfix-1 > "$LOG/D-dmesg-dead.txt" 2> "$LOG/D-dmesg-dead.err" < /dev/null
echo "[new dmesg on kitfix-1: exit $?; stderr: $(cat "$LOG/D-dmesg-dead.err"); $(wc -l < "$LOG/D-dmesg-dead.txt") lines]"
run grep -n -E '^--- ' "$LOG/D-dmesg-dead.txt"
run "$NEW" list

echo "### B2 before: the original stop doesn't wait for the lock (held for 5 s by flock)"
mkdir -p "$F/run/kitfix-dead"
cp "$F/run/kitfix-1/info" "$F/run/kitfix-dead/info"
flock "$K/run/.lock" sleep 5 &
sleep 0.5
run_timed "$OLD" stop kitfix-dead
wait
rm -rf "$F/run/kitfix-dead"
echo "### B2 after: the new stop waits for the lock"
flock "$K/run/.lock" sleep 5 &
sleep 0.5
run_timed "$NEW" stop kitfix-1
wait
run ls "$F/run/kitfix-1"

echo "### B2: a running VM has lost its port file (a stop removed it) while another VM starts"
mkdir -p "$F/run/kitfix-fake"
python3 -c 'import time; time.sleep(600)' xenlab-kitfix-fake,process=xenlab-kitfix-fake &
fake=$!
echo "$fake" > "$F/run/kitfix-fake/qemu.pid"
run "$NEW" list
echo "--- before: the original start dies in free_port"
run "$OLD" start kitfix-1 xen44
run ls "$F/run/kitfix-1"
echo "### B2 after and B4 after: the new start gets past the missing port file, and stops waiting when Xen panics while booting"
run_timed env XEN_ARGS='dom0_mem=8M,max:8M' BOOT_TIMEOUT=120 "$NEW" start kitfix-1 xen44
kill "$fake"
rm -rf "$F/run/kitfix-fake"
"$NEW" dmesg kitfix-1 > "$LOG/D-dmesg-bootcrash-new.txt" 2> "$LOG/D-dmesg-bootcrash-new.err" < /dev/null
echo "[new dmesg: exit $?; stderr: $(cat "$LOG/D-dmesg-bootcrash-new.err"); $(wc -l < "$LOG/D-dmesg-bootcrash-new.txt") lines]"
run grep -n -E '^--- |Panic on CPU|Hardware Dom0 crashed|Manual reset' "$LOG/D-dmesg-bootcrash-new.txt"
run "$NEW" stop kitfix-1
echo "### B4 before: the original waits the whole BOOT_TIMEOUT (60 s here) after the same panic"
run_timed env XEN_ARGS='dom0_mem=8M,max:8M' BOOT_TIMEOUT=60 "$OLD" start kitfix-1 xen44
run bash -c "tr -d '\r' < $F/run/kitfix-1/serial.log | grep -a -n -E 'Panic on CPU|Hardware Dom0 crashed|Manual reset'"
run "$NEW" stop kitfix-1

echo "### B2 after: a stop during another start's locked part waits, then stops the new VM; nothing stays behind"
(
	"$NEW" start kitfix-1 xen44 > "$LOG/D-start-vs-stop.out" 2>&1 < /dev/null
	echo "[start exit $?]" >> "$LOG/D-start-vs-stop.out"
) &
sleep 1
run_timed "$NEW" stop kitfix-1
wait
run cat "$LOG/D-start-vs-stop.out"
run bash -c "pgrep -fa 'xenlab-kitfix-1,process' || echo 'no QEMU for kitfix-1'"
run ls "$F/run/kitfix-1"

echo "### B4 after: dom0 crashes while xenlab xtf runs on kitfix-2, which the new script started"
(
	t0=$SECONDS
	"$NEW" xtf kitfix-2 functional hvm64 > "$LOG/D-crash-xtf-new.txt" 2>&1 < /dev/null
	echo "[new xtf: exit $? after $((SECONDS - t0)) s]" > "$LOG/D-crash-xtf-new.rc"
) &
sleep 4
run timeout 10 "$NEW" ssh kitfix-2 'echo c > /proc/sysrq-trigger' < /dev/null
wait
run cat "$LOG/D-crash-xtf-new.rc"
run tail -n 4 "$LOG/D-crash-xtf-new.txt"
"$NEW" dmesg kitfix-2 > "$LOG/D-crash-dmesg-new.txt" 2> "$LOG/D-crash-dmesg-new.err" < /dev/null
echo "[new dmesg: exit $?; stderr: $(tr '\n' ' ' < "$LOG/D-crash-dmesg-new.err"); $(wc -l < "$LOG/D-crash-dmesg-new.txt") lines]"
run grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed|Loading Xen' "$LOG/D-crash-dmesg-new.txt"
echo "--- does the VM reset after the crash? GRUB's Loading Xen lines in serial.log over the next 90 s"
for _ in 1 2 3; do
	sleep 30
	echo "$(date -u +%T): $(tr -d '\r' < "$F/run/kitfix-2/serial.log" | grep -ac 'Loading Xen ') boots in serial.log"
done
"$NEW" dmesg kitfix-2 > "$LOG/D-crash-dmesg-new-later.txt" 2> "$LOG/D-crash-dmesg-new-later.err" < /dev/null
echo "[new dmesg 90 s later: exit $?; stderr: $(tr '\n' ' ' < "$LOG/D-crash-dmesg-new-later.err"); $(wc -l < "$LOG/D-crash-dmesg-new-later.txt") lines]"
run grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed|Loading Xen' "$LOG/D-crash-dmesg-new-later.txt"

echo "### Clean-up"
run "$NEW" stop kitfix-2
run bash -c "pgrep -fa 'process=xenlab-kitfix' || echo 'no kitfix QEMU left'"
run "$NEW" list
stamp "phase D done"
