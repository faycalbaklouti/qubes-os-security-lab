#!/bin/bash
# EXP-U2-03 live: --required block assignment vs read-only backend device and double attach
B=e2e-u2v-usb; F=e2e-u2v-fe; G=e2e-u2v-b2
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-core-dom0
J0=$(date +%s)
set -x
qvm-shutdown --wait $F 2>/dev/null
# clean previous usb assignments of F
for a in $(qvm-usb list --assignments 2>/dev/null | grep -c .); do :; done
qvm-usb unassign $F 2>&1 | tail -1
qvm-run -p -u root $B "qubesdb-rm /qubes-usb-devices/1-1/; qubesdb-rm /qubes-usb-devices/; qubesdb-write /qubes-usb-devices ''"
qvm-start --skip-if-running $B $G
qvm-run -p -u root $B 'losetup -D; truncate -s 64M /root/ro.img /root/rw.img; echo RO-ORIGINAL | dd of=/root/ro.img conv=notrunc status=none; echo RW-ORIGINAL | dd of=/root/rw.img conv=notrunc status=none; losetup -r /dev/loop0 /root/ro.img; losetup /dev/loop1 /root/rw.img; sleep 2; cat /sys/block/loop0/ro /sys/block/loop1/ro; qubesdb-read /qubes-block-devices/loop0/mode; qubesdb-read /qubes-block-devices/loop1/mode'
qvm-block list $B
: "=== 1. manual attach of the read-only device, asking for read-write: refused ==="
qvm-start $F
qvm-block attach $F $B:loop0 -o read-only=no; echo "rc=$?"
: "=== 2. manual attach without options: attached read-only ==="
qvm-block attach $F $B:loop0; echo "rc=$?"
qvm-block list $B
virsh -c xen dumpxml $F | grep -B3 -A8 loop0
qvm-run -p -u root $F 'cat /sys/block/xvdi/ro'
qvm-block detach $F $B:loop0
qvm-shutdown --wait $F
: "=== 3. --required assignment of the same read-only device, no options ==="
qvm-block assign --required $F $B:loop0; echo "assign rc=$?"
qvm-block list --assignments $B 2>&1 | head
qvm-start $F; echo "qvm-start rc=$?"
virsh -c xen dumpxml $F | grep -B3 -A8 loop0
qvm-run -p -u root $F 'cat /sys/block/xvdi/ro; head -c 12 /dev/xvdi; echo; echo GUEST-WROTE | dd of=/dev/xvdi conv=notrunc oflag=direct 2>&1; sync; head -c 12 /dev/xvdi; echo'
qvm-run -p -u root $B 'head -c 12 /root/ro.img; echo; cat /sys/block/loop0/ro; dmesg | tail -5'
xl block-list $F
set +x
echo "### journal"
journalctl -u qubesd -u libvirtd --since "@$J0" --no-pager | grep -v runuser | tail -30
