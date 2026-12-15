#!/bin/bash
# Boot a throwaway nested Xen (QEMU/KVM, no disks, no network) with a
# busybox-only PV dom0 and run domctl-probe.  Never touches the shared lab.
# Usage: nested-run.sh <xen-binary> <probe-mode> <log-file>
set -u
here=$(cd "$(dirname "$0")" && pwd)
xen=$1
mode=$2
log=$3
timeout 900 qemu-system-x86_64 \
    -enable-kvm -cpu host -smp 2 -m 2048 \
    -nographic -no-reboot -nodefaults -serial stdio \
    -kernel "$xen" \
    -append "console=com1 com1=115200,8n1 dom0_mem=768M,max:768M loglvl=all guest_loglvl=all noreboot" \
    -initrd "$here/nested/vmlinuz console=hvc0 rdinit=/init probe=$mode,$here/nested/initramfs.cpio.gz" \
    > "$log" 2>&1
echo "qemu exit=$? (log: $log)"
