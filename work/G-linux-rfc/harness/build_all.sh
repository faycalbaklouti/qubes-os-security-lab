#!/bin/bash
# Build the touched objects with W=1 KCFLAGS=-Werror at base and after every commit of every series.
L=/srv/qubes-lab/runs/completion-20261212/G-linux-rfc
cd $L/linux || exit 1
declare -A OBJS=(
 [g-usbip-stub]="drivers/usb/usbip/stub_rx.o drivers/usb/usbip/vhci_hcd.o"
 [g-netfront]="drivers/net/xen-netfront.o"
 [g-netback]="drivers/net/xen-netback/netback.o"
 [g-blkfront]="drivers/block/xen-blkfront.o"
 [g-blkback]="drivers/block/xen-blkback/xenbus.o"
 [g-xen]="arch/x86/xen/mmu_pv.o drivers/xen/gntalloc.o drivers/xen/xen-pciback/pci_stub.o"
)
BASE=c7e6e95444f8
rc_all=0
for br in "${!OBJS[@]}"; do
  for c in $BASE $(git rev-list --reverse $BASE..$br); do
    git checkout -q --detach $c
    out=$(nice make O=$L/build W=1 KCFLAGS=-Werror ${OBJS[$br]} 2>&1); rc=$?
    warn=$(echo "$out" | grep -c "warning:")
    echo "[$br] $(git log -1 --format='%h %s') rc=$rc warnings=$warn"
    [ $rc -ne 0 ] && { echo "$out" | tail -20; rc_all=1; }
  done
done
git checkout -q --detach $BASE
exit $rc_all
