#!/bin/bash
# Frontend helper for lane USBIP-YL (runs as root in the throwaway frontend qube).
set -u
KREL=$(uname -r)
case "$1" in
build)
  uname -r
  ls -l /lib/modules/$KREL/build/Makefile || { echo NO_KERNEL_BUILD_DIR; exit 1; }
  echo "in-tree vhci-hcd: $(modinfo -n vhci-hcd) srcversion=$(modinfo -F srcversion vhci-hcd)"
  command -v gcc >/dev/null && command -v make >/dev/null || { echo "NO_COMPILER gcc=$(command -v gcc) make=$(command -v make)"; rpm -q gcc make; exit 1; }
  gcc --version | head -1
  cd /root && tar xzf vhci-6.18.64-src.tgz || exit 1
  sha256sum /root/vhci-6.18.64/vhci_rx.c /root/vhci-6.18.64-yl/vhci_rx.c
  for t in vhci-6.18.64 vhci-6.18.64-yl; do
    make -s -C /lib/modules/$KREL/build M=/root/$t modules || { echo "BUILD_FAILED $t"; exit 1; }
  done
  cp /root/vhci-6.18.64/vhci-hcd.ko /root/vhci-hcd-stock.ko
  cp /root/vhci-6.18.64-yl/vhci-hcd.ko /root/vhci-hcd-yl.ko
  for m in /root/vhci-hcd-stock.ko /root/vhci-hcd-yl.ko; do
    echo "$m srcversion=$(modinfo -F srcversion $m) vermagic=$(modinfo -F vermagic $m)"
  done
  ;;
load)
  modprobe usbip-core
  rmmod vhci_hcd 2>/dev/null
  insmod /root/vhci-hcd-$2.ko && echo "loaded $2 srcversion=$(cat /sys/module/vhci_hcd/srcversion) taint=$(cat /proc/sys/kernel/tainted)"
  ;;
read)
  D=""
  for i in $(seq 1 90); do
    D=$(lsblk -ndo NAME,TRAN | awk '$2=="usb" {print $1; exit}')
    [ -n "$D" ] && break
    sleep 1
  done
  [ -n "$D" ] || { echo "NO_USB_DISK ($2)"; exit 1; }
  lsblk -ndo NAME,SIZE,TRAN,VENDOR,MODEL /dev/$D
  echo "module=$2 srcversion=$(cat /sys/module/vhci_hcd/srcversion)"
  sha256sum /dev/$D
  dd if=/dev/$D of=/dev/null bs=64k iflag=direct 2>&1 | tail -1
  ;;
dmesg)
  dmesg | grep -iE 'vhci|usbip|usb 1-|usb 2-|recv iso|pad_iso|sd |error|warn|BUG|taint' | grep -v 'unlink->seqnum' | tail -80
  ;;
esac
