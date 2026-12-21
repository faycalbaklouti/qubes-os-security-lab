#!/bin/bash
# tV3-crash.sh - R2-N1 (a VM that the original script started crashes, and the watchdog resets it),
# round 1's B4 (a crash while xtf runs) and B1 (a stale port file) on this round's script, and
# the provision step of mkimage.sh (R2-N6) with a real VM as the builder.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase V3"
D1=$XENLAB_RUN/kitfix-1
D2=$XENLAB_RUN/kitfix-2
reset_seen() { [ "$(loads kitfix-1 0)" -ge 2 ]; }

echo "### R2-N1: kitfix-1 started by the original script (no ICH9-LPC.noreboot, no run/NAME/boot)"
run_timed "$OLD" start kitfix-1 xen44
run ls "$D1"
run "$NEW" list --running
run "$NEW" ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id' < /dev/null
"$NEW" dmesg kitfix-1 > "$LOG/V3-dmesg-orig-vm.txt" 2> "$LOG/V3-dmesg-orig-vm.err" < /dev/null
echo "[this round's dmesg on the original's VM: exit $?; stderr: '$(cat "$LOG/V3-dmesg-orig-vm.err")'; $(wc -l < "$LOG/V3-dmesg-orig-vm.txt") lines]"
echo "--- $(ts) dom0 crashes (sysrq c)"
run timeout 10 "$NEW" ssh kitfix-1 'echo c > /proc/sysrq-trigger' < /dev/null
"$NEW" dmesg kitfix-1 > "$LOG/V3-dmesg-crashed.txt" 2> "$LOG/V3-dmesg-crashed.err" < /dev/null
echo "[this round's dmesg right after the crash: exit $?; stderr: $(tr '\n' ' ' < "$LOG/V3-dmesg-crashed.err")]"
run grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed|Loading Xen' "$LOG/V3-dmesg-crashed.txt"
echo "--- waiting for the watchdog reset (GRUB loads Xen a second time), then for ssh"
poll 180 reset_seen
echo "--- $(ts) GRUB loaded Xen again"
run wait_ssh kitfix-1 180
for s in "$R1" "$NEW"; do
	tag=$(label "$s" | tr ' ' -)
	"$s" dmesg kitfix-1 > "$LOG/V3-dmesg-reset-$tag.txt" 2> "$LOG/V3-dmesg-reset-$tag.err" < /dev/null
	echo "[$(label "$s") dmesg after the reset: exit $?; stderr: '$(tr '\n' ' ' < "$LOG/V3-dmesg-reset-$tag.err")']"
	run grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed|Loading Xen' "$LOG/V3-dmesg-reset-$tag.txt"
done
run "$NEW" stop kitfix-1
run ls "$D1"

echo "### Round 1's B4 on this round's script: dom0 crashes while xtf runs on kitfix-2"
run_timed "$NEW" start kitfix-2 xen44
(
	t0=$SECONDS
	"$NEW" xtf kitfix-2 functional hvm64 > "$LOG/V3-crash-xtf.txt" 2>&1 < /dev/null
	echo "[xtf: exit $? after $((SECONDS - t0)) s]" > "$LOG/V3-crash-xtf.rc"
) &
sleep 5
echo "--- $(ts) dom0 crashes (sysrq c)"
run timeout 10 "$NEW" ssh kitfix-2 'echo c > /proc/sysrq-trigger' < /dev/null
wait
run cat "$LOG/V3-crash-xtf.rc"
run tail -n 3 "$LOG/V3-crash-xtf.txt"
"$NEW" dmesg kitfix-2 > "$LOG/V3-dmesg-crash.txt" 2> "$LOG/V3-dmesg-crash.err" < /dev/null
echo "[dmesg: exit $?; stderr: $(tr '\n' ' ' < "$LOG/V3-dmesg-crash.err")]"
run grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed|Loading Xen' "$LOG/V3-dmesg-crash.txt"
echo "--- the crashed VM stays halted: GRUB's loads of Xen in serial.log over the next 90 s"
for _ in 1 2 3; do
	sleep 30
	echo "$(ts): $(loads kitfix-2 0)"
done
run "$NEW" stop kitfix-2

echo "### Round 1's B1 on this round's script: a dead VM's port file names another VM's port"
run_timed "$NEW" start kitfix-1 xen43
run_timed "$NEW" start kitfix-2 xen44
p2=$(cat "$D2/port")
echo "--- $(ts) killing kitfix-1's QEMU (pid $(cat "$D1/qemu.pid")), so that its port file stays, and writing kitfix-2's port $p2 into it (was $(cat "$D1/port"))"
kill -9 "$(cat "$D1/qemu.pid")"
sleep 1
echo "$p2" > "$D1/port"
echo "kitfix-2 runs xen44, and its boot_id is $(sed -n 's/^boot_id=//p' "$D2/boot")"
run "$OLD" ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id; hostname' < /dev/null
for c in "ssh kitfix-1 hostname" "xtf kitfix-1 test-pv64-example" "copy kitfix-1 /etc/hostname /root/" "reboot kitfix-1" "console kitfix-1"; do
	# shellcheck disable=SC2086 # the words are the command's arguments
	run "$NEW" $c < /dev/null
done
"$NEW" dmesg kitfix-1 > "$LOG/V3-dmesg-dead.txt" 2> "$LOG/V3-dmesg-dead.err" < /dev/null
echo "[dmesg on the dead VM: exit $?; stderr: $(tr '\n' ' ' < "$LOG/V3-dmesg-dead.err"); $(wc -l < "$LOG/V3-dmesg-dead.txt") lines]"
run "$NEW" stop kitfix-1

echo "### R2-N6 against a real VM: this round's provision step with kitfix-2 as the builder VM"
P=$LOG/mkimage-live
rm -rf "$P"
mkdir -p "$P/kit/build"
ln -s "$K/keys" "$P/kit/keys"
sed -e "s|^K=/srv/qubes-lab/xenlab\$|K=$P/kit|" -e "s|PORT=22391 ;;|PORT=$p2 ;;|" "$F/build/mkimage.sh" > "$P/mkimage.sh"
run diff "$F/build/mkimage.sh" "$P/mkimage.sh"
run "$NEW" ssh kitfix-2 'cat > /root/provision.sh' < "$F/build/provision.sh"
run "$NEW" ssh kitfix-2 'cat > /root/08_xenlab' < "$F/build/08_xenlab"
run "$NEW" ssh kitfix-2 'rm /var/lib/xenlab-build/xtf && make -C /opt/xtf clean > /dev/null &&
	echo "=== an earlier run: provision xen44 finished: xtf" > /root/provision.log && ls /var/lib/xenlab-build' < /dev/null
provision_runs() { "$NEW" ssh kitfix-2 'pgrep -f "^bash /root/provision.sh"' < /dev/null > /dev/null; }
(
	t0=$SECONDS
	bash "$P/mkimage.sh" xen44 provision xtf > "$P/first.out" 2>&1
	echo "[first provision step: exit $? after $((SECONDS - t0)) s]" >> "$P/first.out"
) &
poll 60 provision_runs
echo "--- $(ts) provision.sh runs; the same step started again waits for it"
t0=$SECONDS
bash "$P/mkimage.sh" xen44 provision xtf 2>&1
echo "[second provision step: exit $? after $((SECONDS - t0)) s]"
wait
run cat "$P/first.out"
run "$NEW" ssh kitfix-2 'echo "xtf starts: $(grep -c "xtf: start" /root/provision.log)"; tail -n 3 /root/provision.log; ls /var/lib/xenlab-build' < /dev/null
run "$NEW" stop kitfix-2
run qemus kitfix-1
run qemus kitfix-2
run "$NEW" list
stamp "phase V3 done"
