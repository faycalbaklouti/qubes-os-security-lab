#!/bin/busybox sh
/bin/busybox --install -s /bin
export PATH=/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null
echo "EXPU70_GUEST_UP kernel=$(uname -r) cmdline=$(cat /proc/cmdline)"
case "$(cat /proc/cmdline)" in
*mode=mmio*)
	sleep 3
	for i in 1 2 3; do
		devmem 0x200000050 32 0
		echo "NOTIFY_WRITTEN $i"
		sleep 1
	done
	;;
*mode=dmabuf*)
	sleep 2
	/dmabuf_test
	;;
esac
echo "GUEST_KERNEL_WARNINGS_BEGIN"
dmesg | grep -E "WARNING|BUG|KFENCE|Oops|corruption|ODEBUG|circular|inconsistent|refcount_t|use-after-free|general protection" | head -40
echo "GUEST_KERNEL_WARNINGS_END"
echo "EXPU70_GUEST_DONE"
while true; do sleep 3600; done
