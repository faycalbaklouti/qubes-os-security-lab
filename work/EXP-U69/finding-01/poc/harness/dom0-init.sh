#!/bin/bash
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
ln -sf /proc/self/fd /dev/fd
mkdir -p /dev/pts /dev/shm
mount -t devpts devpts /dev/pts
mount -t tmpfs tmpfs /run
mount -t tmpfs tmpfs /tmp
mount -o remount,rw /
mount -t debugfs debugfs /sys/kernel/debug
mount -t tracefs tracefs /sys/kernel/tracing 2>/dev/null
mount -t xenfs xenfs /proc/xen
mkdir -p /var/run/xen /run/xen /var/log/xen/console /var/lib/xen /var/lib/xenstored /run/sshd
hostname exp-u69-dom0
ip link set lo up
ip link set eth0 up
ip addr add 10.0.2.15/24 dev eth0
ip route add default via 10.0.2.2
/usr/sbin/xenstored --pid-file=/run/xenstored.pid
/usr/lib/xen/bin/xen-init-dom0
/usr/sbin/xenconsoled --pid-file=/run/xenconsoled.pid --log=guest --log-dir=/var/log/xen/console
ssh-keygen -A
/usr/sbin/sshd -o PermitRootLogin=prohibit-password
echo "EXPU69_DOM0_READY $(uname -r) boot_id=$(cat /proc/sys/kernel/random/boot_id)" > /dev/hvc0
while true; do sleep 3600; done
