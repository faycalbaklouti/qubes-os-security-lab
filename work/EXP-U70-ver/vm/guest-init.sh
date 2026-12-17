#!/bin/busybox sh
/bin/busybox --install -s /bin
export PATH=/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
echo "VER_GUEST_UP kernel=$(uname -r) cmdline=$(cat /proc/cmdline)"
case "$(cat /proc/cmdline)" in
*mode=mmio*)
	sleep 3
	devmem 0x2000000d0 32 0xdeadc0de
	echo "GUEST_WROTE_PAYLOAD 0xdeadc0de"
	sleep 1
	for i in 1 2 3; do
		devmem 0x200000050 32 0
		echo "NOTIFY_WRITTEN $i"
		sleep 1
	done
	;;
esac
echo "VER_GUEST_DONE"
while true; do sleep 3600; done
