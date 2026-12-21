#!/bin/bash
# verify.sh - the XEN-LABKIT-20261221 verification run, through the xenlab commands only.
set -u

run() {
	echo "\$ $*"
	"$@" 2>&1
	echo "[exit $?]"
	echo
}

timed_start() {
	local t0 t1 port
	echo "\$ xenlab start $*"
	t0=$(date +%s.%N)
	port=$(xenlab start "$@" 2> /tmp/xenlab-start.$$)
	local rc=$?
	t1=$(date +%s.%N)
	cat /tmp/xenlab-start.$$
	rm -f /tmp/xenlab-start.$$
	echo "$port"
	echo "[exit $rc; wall time $(echo "$t1 - $t0" | bc) s]"
	echo
}

echo "=== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) $(date -u +%FT%TZ)"
echo "=== $(qemu-system-x86_64 --version | head -1)"
echo "=== $(grep MemAvailable /proc/meminfo)"
echo

for vm in "v44r xen44 release" "v44d xen44 debug" "v43r xen43 release" "v43d xen43 debug"; do
	set -- $vm
	timed_start "$1" "$2" "$3"
done

run xenlab list

for name in v44r v44d v43r v43d; do
	echo "################ $name"
	run xenlab ssh "$name" 'xl info | grep -E "^(xen_version|xen_commandline|virt_caps|cc_compiler|total_memory|nr_cpus)"'
	run xenlab ssh "$name" 'xl dmesg | grep -m1 "Xen version"; uname -r; dpkg-query -W -f="\${Package} \${Version}\n" linux-image-amd64'
	run xenlab xtf "$name" test-pv64-example
	run xenlab xtf "$name" test-hvm64-example
	run xenlab ssh "$name" 'xl list'
done

echo "################ copy and dmesg"
echo "copied by xenlab copy" > /tmp/xenlab-copy.$$
run xenlab copy v44r /tmp/xenlab-copy.$$ /root/copied.txt
rm -f /tmp/xenlab-copy.$$
run xenlab ssh v44r cat /root/copied.txt
run bash -c 'xenlab dmesg v43d | tail -n 12'
run bash -c 'tr -d "\r" < /srv/qubes-lab/xenlab/run/v43d/serial.log | grep -a -m4 -E "GNU GRUB|Loading Xen|Xen version|Debian GNU/Linux 13"'

for name in v44r v44d v43r v43d; do
	run xenlab stop "$name"
done
run xenlab list
run bash -c 'ls /srv/qubes-lab/xenlab/run/*/disk.qcow2 2>&1'
echo "=== $(grep MemAvailable /proc/meminfo) ksm_run $(cat /sys/kernel/mm/ksm/run) $(date -u +%FT%TZ)"
