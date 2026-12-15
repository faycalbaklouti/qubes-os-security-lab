#!/bin/bash
# GX-blk end-to-end tests (run in dom0 of the bare-metal Qubes OS 4.3.2 host).
# Usage: gx-blk.sh <case> <label>
#   cases: regression | blkfront1 | blkfront2 | blkback1
# The kernels the two qubes run are set beforehand with "gx-blk.sh boot <qube> <kernel>".
# Backend qube e2e-gx-blkb exports /dev/loop0 (64 MiB file); frontend qube e2e-gx-blkf
# gets it as xvdi with qvm-block. Logs go to /root/e2e/GX-blk/logs/<case>-<label>/.
set -u
B=e2e-gx-blkb
F=e2e-gx-blkf
DEV=$B:loop0
VDEV=51840                       # xvdi
CON=/var/log/xen/console
BASE=/root/e2e/GX-blk

say() { echo "[$(date -u +%T)] $*"; }
runb() { qvm-run -u root -p --no-gui $B "$1"; }
runf() { qvm-run -u root -p --no-gui $F "$1"; }
xlstate() { xl list $1 2>/dev/null | awk 'NR==2{print $5}'; }
alive() { st=$(xlstate $1); [ -n "$st" ] && ! echo "$st" | grep -q c; }

boot() {  # boot <qube> <kernel> [extra kernelopts]
	qvm-shutdown --wait --timeout 60 $1 2>/dev/null || qvm-kill $1 2>/dev/null
	qvm-prefs $1 kernel "$2"
	qvm-prefs $1 kernelopts "swiotlb=2048 ${3:-}"
	qvm-start $1
	qvm-run -u root -p --no-gui $1 'uname -a; cat /proc/cmdline'
}

prep_backend() {  # loop device on a persistent 64 MiB file
	runb 'test -f /home/user/disk.img || truncate -s 64M /home/user/disk.img
	      losetup -j /home/user/disk.img | grep -q loop0 || losetup /dev/loop0 /home/user/disk.img
	      losetup -l /dev/loop0'
	for i in $(seq 20); do qvm-block list $B | grep -q loop0 && break; sleep 1; done
	qvm-block list $B
}

start_case() {
	OUT=$BASE/logs/$1-$2
	mkdir -p $OUT
	exec > >(tee -a $OUT/transcript.txt) 2>&1
	say "case $1 label $2"
	for q in $B $F; do
		echo "$q kernel=$(qvm-prefs $q kernel) kernelopts=$(qvm-prefs $q kernelopts)"
		eval "OFF_$(echo $q | tr -d '-')=\$(stat -c %s $CON/guest-$q.log 2>/dev/null || echo 0)"
	done
	runb 'uname -r'; runf 'uname -r'
}

end_case() {
	sleep 3
	for q in $B $F; do
		v=OFF_$(echo $q | tr -d '-')
		tail -c +$((${!v} + 1)) $CON/guest-$q.log > $OUT/console-$q.log
		xl list $q > $OUT/xl-list-$q.txt 2>&1
		if [ -n "$(xlstate $q)" ] && ! alive $q; then
			echo "$q: domain CRASHED (xl state $(xlstate $q))"
		elif qvm-check --running $q >/dev/null 2>&1 &&
		     timeout 30 qvm-run -u root -p --no-gui $q 'dmesg' > $OUT/dmesg-$q.txt 2>&1; then
			echo "$q: alive, dmesg saved"
		else
			echo "$q: not answering"
		fi
		echo "$q console: $(grep -c -E 'BUG|WARNING|Oops|Kernel panic' $OUT/console-$q.log) BUG/WARNING/Oops/panic lines"
		grep -E 'kernel BUG|WARNING:|Oops|Kernel panic|disabled for further|illegal number|blkback_badrsp|event-channel|xen-blkback|blkfront' \
			$OUT/console-$q.log | head -20
	done
}

case_regression() {
	prep_backend
	qvm-block attach $F $DEV
	runf 'set -e; for i in $(seq 20); do [ -b /dev/xvdi ] && break; sleep 0.5; done
	      lsblk /dev/xvdi
	      mkfs.ext4 -q -F /dev/xvdi
	      mkdir -p /mnt/t && mount /dev/xvdi /mnt/t
	      dd if=/dev/urandom of=/mnt/t/data bs=1M count=32 status=none
	      sync
	      sha256sum /mnt/t/data | tee /root/data.sha
	      umount /mnt/t'
	qvm-block detach $F $DEV
	runf 'lsblk /dev/xvdi 2>&1 | tail -1'
	qvm-block attach $F $DEV
	runf 'set -e; for i in $(seq 20); do [ -b /dev/xvdi ] && break; sleep 0.5; done
	      echo 3 > /proc/sys/vm/drop_caches
	      mount /dev/xvdi /mnt/t
	      (cd /mnt/t && sha256sum -c /root/data.sha)
	      umount /mnt/t'
	say "capacity change: grow the backing file to 96 MiB while attached"
	runb 'truncate -s 96M /home/user/disk.img; losetup -c /dev/loop0; blockdev --getsize64 /dev/loop0'
	runf 'dd if=/dev/xvdi of=/dev/null bs=4k count=1 iflag=direct status=none; sleep 2;
	      blockdev --getsize64 /dev/xvdi; dmesg | grep -i "capacity" | tail -3'
	runb 'truncate -s 64M /home/user/disk.img; losetup -c /dev/loop0'
	runf 'dd if=/dev/xvdi of=/dev/null bs=4k count=1 iflag=direct status=none; sleep 2; blockdev --getsize64 /dev/xvdi'
	qvm-block detach $F $DEV
	say "persistent attach: restart the frontend qube with the device attached"
	qvm-block attach --persistent $F $DEV
	sha=$(runf 'cat /root/data.sha')
	qvm-shutdown --wait --timeout 60 $F
	qvm-start $F
	qvm-block list $F
	runf "set -e; for i in \$(seq 20); do [ -b /dev/xvdi ] && break; sleep 0.5; done
	      echo '$sha' > /root/data.sha
	      mkdir -p /mnt/t && mount /dev/xvdi /mnt/t
	      (cd /mnt/t && sha256sum -c /root/data.sha)
	      umount /mnt/t"
	qvm-block unassign $F $DEV
	qvm-block detach $F $DEV
	qvm-block list $B
	runf 'lsblk /dev/xvdi 2>&1 | tail -1'
	echo "regression done"
}

case_blkfront1() {  # backend goes Closing -> Connected
	prep_backend
	qvm-block attach $F $DEV
	runf 'for i in $(seq 20); do [ -b /dev/xvdi ] && break; sleep 0.5; done; lsblk /dev/xvdi'
	FID=$(xl domid $F)
	P=backend/vbd/$FID/$VDEV
	say "in $B: xenstore-write $P/state 5; sleep 1; xenstore-write $P/state 4"
	runb "xenstore-read $P/state; xenstore-write $P/state 5; sleep 1; xenstore-read $P/state;
	      xenstore-read /local/domain/$FID/device/vbd/$VDEV/state; xenstore-write $P/state 4"
	sleep 5
	if alive $F; then runf "xenstore-read device/vbd/$VDEV/state; lsblk /dev/xvdi 2>&1 | tail -1; echo frontend alive"; fi
}

case_blkfront2() {  # bogus response, then backend writes Connected again
	prep_backend
	qvm-block attach $F $DEV
	runf 'for i in $(seq 20); do [ -b /dev/xvdi ] && break; sleep 0.5; done; lsblk /dev/xvdi
	      dd if=/dev/xvdi of=/dev/null bs=1M count=4 iflag=direct status=none; echo read ok'
	FID=$(xl domid $F)
	P=backend/vbd/$FID/$VDEV
	say "in $B: insmod blkback_badrsp.ko dev=vbd-$FID-$VDEV"
	runb "insmod /home/user/blkback_badrsp.ko dev=vbd-$FID-$VDEV; rmmod blkback_badrsp; dmesg | grep blkback_badrsp | tail -1"
	sleep 2
	runf 'dmesg | grep -E "illegal|disabled for further" | tail -2'
	say "in $B: xenstore-write $P/state 4"
	runb "xenstore-write $P/state 4"
	sleep 5
	if alive $F; then runf "xenstore-read device/vbd/$VDEV/state; echo frontend alive"; fi
}

case_blkback1() {  # frontend says Initialised without ring details
	prep_backend
	runf 'echo 0 > /sys/bus/xen/drivers_autoprobe; echo drivers_autoprobe=$(cat /sys/bus/xen/drivers_autoprobe)'
	qvm-block attach $F $DEV
	FID=$(xl domid $F)
	runf "ls -l /sys/bus/xen/devices/vbd-$VDEV/driver 2>&1 | tail -1; xenstore-ls device/vbd/$VDEV"
	runb "xenstore-read backend/vbd/$FID/$VDEV/state"
	say "in $F: xenstore-write device/vbd/$VDEV/state 3 (no ring-ref, no event-channel)"
	runf "xenstore-write device/vbd/$VDEV/state 3"
	sleep 3
	runb "xenstore-read backend/vbd/$FID/$VDEV/state; xenstore-read error/backend/vbd/$FID/$VDEV/error 2>&1"
	runf 'echo 1 > /sys/bus/xen/drivers_autoprobe'
}

cleanup_attach() {
	qvm-block detach $F $DEV 2>/dev/null
	qvm-block list $B | grep -q "attached" && echo "WARN: $DEV still attached"
	true
}

cmd=$1; shift
case $cmd in
boot) boot "$@" ;;
prep) prep_backend ;;
regression|blkfront1|blkfront2|blkback1)
	start_case $cmd "$1"
	case_$cmd
	end_case
	cleanup_attach
	;;
*) echo "unknown"; exit 2 ;;
esac
