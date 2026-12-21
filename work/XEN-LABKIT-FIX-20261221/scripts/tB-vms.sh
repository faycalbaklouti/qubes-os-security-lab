#!/bin/bash
# tB-vms.sh - kitfix-1 from the new script (as root), kitfix-2 from the original (as root).
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase B"

echo "### B3 after, B5: root starts kitfix-1 (debug) with XEN_ARGS through the new script"
run_timed sudo env XEN_ARGS=dom0_max_vcpus=2 BOOT_TIMEOUT=300 XENLAB_RUN="$F/run" "$NEW" start kitfix-1 xen44 debug
run cat "$F/run/kitfix-1/info" "$F/run/kitfix-1/boot"
run "$NEW" ssh kitfix-1 'xl info xen_commandline; echo "dom0 vcpus: $(xl vcpu-list 0 | tail -n +2 | wc -l)"; xl dmesg | grep -m1 "Xen version"' < /dev/null

echo "### B3 before: root starts kitfix-2 with the same XEN_ARGS through the original script"
run_timed sudo env XEN_ARGS=dom0_max_vcpus=2 "$OLD" start kitfix-2 xen44
run cat "$F/run/kitfix-2/info"
run "$NEW" ssh kitfix-2 'xl info xen_commandline; echo "dom0 vcpus: $(xl vcpu-list 0 | tail -n +2 | wc -l)"' < /dev/null
run ls "$F/run/kitfix-1" "$F/run/kitfix-2"

echo "### Compatibility: the new script's list, ssh and dmesg on kitfix-2, which the original started"
run "$NEW" list
run "$NEW" ssh kitfix-2 hostname < /dev/null
"$NEW" dmesg kitfix-2 > "$LOG/compat-dmesg-kitfix-2.txt" 2>&1 < /dev/null
echo "[new dmesg on kitfix-2: exit $?, $(wc -l < "$LOG/compat-dmesg-kitfix-2.txt") lines]"
run head -n 8 "$LOG/compat-dmesg-kitfix-2.txt"
run grep -n -E '^--- ' "$LOG/compat-dmesg-kitfix-2.txt"
echo "### The kit's own list has no kitfix VM"
run xenlab list

echo "### N1 before: copying a directory to its own name a second time nests the new copy"
W=$F/test/copysrc
rm -rf "$W"
mkdir -p "$W/mytest"
echo v1 > "$W/mytest/main.c"
echo dashfile > "$W/-dashfile"
cd "$W" || exit 1
run "$NEW" ssh kitfix-1 'rm -rf /root/n1old /root/n1new; mkdir /root/n1old /root/n1new' < /dev/null
run "$OLD" copy kitfix-1 ./mytest /root/n1old/mytest
echo v2 > mytest/main.c
run "$OLD" copy kitfix-1 ./mytest /root/n1old/mytest
run "$NEW" ssh kitfix-1 'cd /root/n1old && find . -type f | sort | xargs grep -H .' < /dev/null
echo "### N1 after: the README's form copies into the parent directory and updates in place"
echo v1 > mytest/main.c
run "$NEW" copy kitfix-1 ./mytest /root/n1new/
echo v2 > mytest/main.c
run "$NEW" copy kitfix-1 ./mytest /root/n1new/
run "$NEW" ssh kitfix-1 'cd /root/n1new && find . -type f | sort | xargs grep -H .' < /dev/null
echo "### N1: a local file whose name starts with a dash"
run "$OLD" copy kitfix-1 -dashfile /root/
run "$NEW" copy kitfix-1 -dashfile /root/
run "$NEW" ssh kitfix-1 'cat /root/-dashfile' < /dev/null
cd / && rm -rf "$W"

echo "### N6: xenlab console logs in on the serial console and leaves on Ctrl-]"
(
	sleep 2
	printf '\r'
	sleep 2
	printf 'root\r'
	sleep 3
	printf 'echo CONSOLE-OK $(hostname)\r'
	sleep 2
	printf '\035'
) | timeout 30 script -qfec "$NEW console kitfix-1" /dev/null > "$LOG/console.txt" 2>&1
echo "[console: exit $?]"
tr -d '\r' < "$LOG/console.txt" | grep -a -E 'login:|CONSOLE-OK' | head -n 5
echo

echo "### N4: a one-shot reboot into release shows in list; a plain reboot boots debug again"
run_timed "$NEW" reboot kitfix-1 release
run "$NEW" list --running
run "$NEW" ssh kitfix-1 'xl dmesg | grep -m1 "Xen version"; xl info xen_commandline' < /dev/null
run cat "$F/run/kitfix-1/boot"
run_timed "$NEW" reboot kitfix-1
run "$NEW" list --running
run "$NEW" ssh kitfix-1 'xl dmesg | grep -m1 "Xen version"' < /dev/null

echo "### N5: a kit VM reaches the lab host's sshd at 10.0.2.2"
run "$NEW" ssh kitfix-1 'timeout 5 bash -c "exec 3<>/dev/tcp/10.0.2.2/22; head -c 21 <&3"; echo' < /dev/null

echo "### N2 facts in the current xen44 image"
run "$NEW" ssh kitfix-1 'systemctl is-enabled apt-listchanges.timer dpkg-db-backup.timer apt-daily.timer man-db.timer fstrim.timer; ls /usr/src/xen-build/debug/xen-syms /usr/src/xen-build/debug/xen-syms.map; ls /usr/lib/debug/' < /dev/null
"$NEW" ssh kitfix-1 cat /boot/xen-4.22.0.config < /dev/null > "$LOG/xen44-release.config"
run diff /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/.config "$LOG/xen44-release.config"

echo "### B4: xl dmesg hangs in dom0 (xl replaced by a sleeper)"
run "$NEW" ssh kitfix-1 'p=$(command -v xl) && mv "$p" "$p.real" && printf "#!/bin/sh\nexec sleep 3600\n" > "$p" && chmod 755 "$p" && echo "replaced $p"' < /dev/null
t0=$SECONDS
"$NEW" dmesg kitfix-1 > "$LOG/B4-dmesg-hang-new.txt" 2> "$LOG/B4-dmesg-hang-new.err" < /dev/null
echo "[new dmesg: exit $? after $((SECONDS - t0)) s; stderr: $(cat "$LOG/B4-dmesg-hang-new.err")]"
run grep -n -E '^--- ' "$LOG/B4-dmesg-hang-new.txt"
t0=$SECONDS
timeout 40 "$OLD" dmesg kitfix-1 > "$LOG/B4-dmesg-hang-old.txt" 2>&1 < /dev/null
echo "[original dmesg under timeout 40: exit $? after $((SECONDS - t0)) s; $(wc -l < "$LOG/B4-dmesg-hang-old.txt") lines of output]"
echo
run "$NEW" ssh kitfix-1 'p=$(command -v xl.real) && mv "$p" "${p%.real}"; pkill -f "^sleep 3600$"; xl info xen_version' < /dev/null

echo "### B4: a reset during xenlab xtf (QMP system_reset stands in for a triple fault)"
run "$NEW" ssh kitfix-1 'cd /opt/xtf && ./xtf-runner --list functional | wc -l' < /dev/null
(
	t0=$SECONDS
	"$NEW" xtf kitfix-1 functional > "$LOG/B4-reset-xtf-new.txt" 2>&1 < /dev/null
	echo "[new xtf: exit $? after $((SECONDS - t0)) s]" > "$LOG/B4-reset-xtf-new.rc"
) &
sleep 6
run bash -c "printf '{\"execute\":\"qmp_capabilities\"}\n{\"execute\":\"system_reset\"}\n' | socat -t 2 - UNIX-CONNECT:$F/run/kitfix-1/qmp.sock"
wait
run cat "$LOG/B4-reset-xtf-new.rc"
run tail -n 3 "$LOG/B4-reset-xtf-new.txt"
run wait_ssh kitfix-1 180
"$NEW" dmesg kitfix-1 > "$LOG/B4-reset-dmesg-new.txt" 2> "$LOG/B4-reset-dmesg-new.err" < /dev/null
echo "[new dmesg after the reset: exit $?; stderr: $(cat "$LOG/B4-reset-dmesg-new.err")]"
echo
run "$NEW" xtf kitfix-1 test-pv64-example

echo "### B4: dom0 crashes while xenlab xtf runs, once through the original script and once through the new one"
(
	t0=$SECONDS
	"$OLD" xtf kitfix-2 functional pv64 > "$LOG/B4-crash-xtf-old.txt" 2>&1 < /dev/null
	echo "[original xtf: exit $? after $((SECONDS - t0)) s]" > "$LOG/B4-crash-xtf-old.rc"
) &
(
	t0=$SECONDS
	"$NEW" xtf kitfix-2 functional hvm64 > "$LOG/B4-crash-xtf-new.txt" 2>&1 < /dev/null
	echo "[new xtf: exit $? after $((SECONDS - t0)) s]" > "$LOG/B4-crash-xtf-new.rc"
) &
sleep 4
run timeout 10 "$NEW" ssh kitfix-2 'echo c > /proc/sysrq-trigger' < /dev/null
wait
run cat "$LOG/B4-crash-xtf-old.rc" "$LOG/B4-crash-xtf-new.rc"
run tail -n 3 "$LOG/B4-crash-xtf-old.txt"
run tail -n 3 "$LOG/B4-crash-xtf-new.txt"
"$NEW" dmesg kitfix-2 > "$LOG/B4-crash-dmesg-new.txt" 2> "$LOG/B4-crash-dmesg-new.err" < /dev/null
echo "[new dmesg after the crash: exit $?; $(wc -l < "$LOG/B4-crash-dmesg-new.txt") lines; stderr: $(cat "$LOG/B4-crash-dmesg-new.err")]"
run grep -n -E '^--- |Kernel panic|Hardware Dom0 crashed' "$LOG/B4-crash-dmesg-new.txt"
"$OLD" dmesg kitfix-2 > "$LOG/B4-crash-dmesg-old.txt" 2>&1 < /dev/null
echo "[original dmesg after the crash: exit $?; $(wc -l < "$LOG/B4-crash-dmesg-old.txt") lines]"
run grep -n -E 'Kernel panic|Hardware Dom0 crashed' "$LOG/B4-crash-dmesg-old.txt"

echo "### Compatibility: the new script stops kitfix-2, which the original started"
run "$NEW" stop kitfix-2
run ls "$F/run/kitfix-2"
run "$NEW" list
stamp "phase B done"
