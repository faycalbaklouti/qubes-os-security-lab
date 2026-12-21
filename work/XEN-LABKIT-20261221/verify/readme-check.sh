#!/bin/bash
# readme-check.sh - the README's rebuild, reboot, results-mode and serial console recipes.
set -u
run() {
	echo "\$ $*"
	"$@" 2>&1
	echo "[exit $?]"
	echo
}
N=rcheck44
xenlab start "$N" xen44 > /dev/null || exit 1
run xenlab ssh "$N" 'xl dmesg | grep -m1 "Xen version"' < /dev/null

echo '### rebuild the debug hypervisor after touching one source file, and install it'
t0=$SECONDS
run xenlab ssh "$N" 'cd /usr/src/xen-4.22.0 && touch xen/common/kernel.c && make -C xen O=/usr/src/xen-build/debug -j4 > /tmp/build.log 2>&1; echo "make rc=$?"; tail -2 /tmp/build.log; cp /usr/src/xen-build/debug/xen.gz "/boot/xen-4.22.0~debug.gz"' < /dev/null
echo "rebuild and install took $((SECONDS - t0)) s"
echo
echo '### boot the rebuilt debug hypervisor once'
run xenlab reboot "$N" debug
run xenlab ssh "$N" 'xl dmesg | grep -m1 "Xen version"; grep next_entry /boot/grub/grubenv' < /dev/null
echo '### a plain reboot goes back to the build chosen at start (release)'
run xenlab reboot "$N"
run xenlab ssh "$N" 'xl dmesg | grep -m1 "Xen version"' < /dev/null
run xenlab reboot "$N" fast

echo '### rebuild and install one tools directory'
run xenlab ssh "$N" 'cd /usr/src/xen-4.22.0 && touch tools/xl/xl.c && make -C tools/xl -j4 > /tmp/xl.log 2>&1 && make -C tools/xl install >> /tmp/xl.log 2>&1; echo "rc=$?"; ls -la --time-style=+%T /usr/sbin/xl; xl info xen_version' < /dev/null

echo '### results mode override'
run xenlab xtf "$N" test-hvm64-example --results-mode=console

echo '### serial console login'
D=/srv/qubes-lab/xenlab/run/$N
(
	sleep 1
	printf '\r'
	sleep 2
	printf 'root\r'
	sleep 3
	printf 'echo SERIAL-LOGIN-OK $(hostname)\r'
	sleep 2
) | timeout 15 socat - "UNIX-CONNECT:$D/serial.sock" 2>&1 | tr -d '\r' | grep -a -E "login:|SERIAL-LOGIN-OK|Password" | head -5
echo
run xenlab stop "$N"
