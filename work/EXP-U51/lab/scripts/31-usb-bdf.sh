#!/bin/bash
exec 2>&1
echo "=== EXP-U51 31-usb-bdf $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
T=e2e-exp-u51-usbtarget
qvm-check -q $T 2>/dev/null || qvm-create -t fedora-44-xfce -l red $T
qvm-prefs $T virt_mode hvm; qvm-prefs $T netvm ''
echo "### dom0 view: qvm-pci (the controller that sys-usb holds)"; qvm-pci | grep -E "00_04.0|00_06.0|PCI_USB"
echo "### devices sys-usb exposes (qvm-usb)"; qvm-usb
page_method() {
  echo "--- in the USB qube (page: run lsusb and readlink there)"
  qvm-run -p --no-gui sys-usb 'lsusb'
  BUS=$(qvm-run -p --no-gui sys-usb 'lsusb' | awk '/46f4:0001/ {print $2+0}')
  echo "USB stick (46f4:0001) is on bus $BUS"
  LINK=$(qvm-run -p --no-gui sys-usb "readlink /sys/bus/usb/devices/usb$BUS")
  echo "readlink /sys/bus/usb/devices/usb$BUS -> $LINK"
  BDF=$(echo "$LINK" | sed -n 's#.*/pci0000:00/0000:\([0-9a-f:.]*\)/usb[0-9]*#\1#p')
  echo "page: the text between /pci0000:00/0000: and /usb$BUS is the BDF -> $BDF"
  PAGEID="dom0:$(echo $BDF | tr : _)"
  echo "page command: qvm-pci attach --persistent $T $PAGEID"
  qvm-pci attach --persistent $T $PAGEID; echo "rc=$?"
  echo "assigned to $T now:"; qvm-pci list $T
  echo "dom0 device at that address:"; qvm-pci | grep "$(echo $BDF | tr : _)"; lspci -nn -s $BDF
  qvm-pci detach $T $PAGEID 2>&1; echo "unassigned rc=$?"; qvm-pci list $T
}
patched_method() {
  echo "--- patched: in the USB qube, readlink gives the qube's own PCI address; map it to dom0 by vendor:device ID"
  BUS=$(qvm-run -p --no-gui sys-usb 'lsusb' | awk '/46f4:0001/ {print $2+0}')
  QBDF=$(qvm-run -p --no-gui sys-usb "readlink /sys/bus/usb/devices/usb$BUS" | sed -n 's#.*/\([0-9a-f]*:[0-9a-f]*\.[0-9a-f]\)/usb[0-9]*#\1#p')
  echo "address inside the USB qube: $QBDF"
  IDS=$(qvm-run -p --no-gui sys-usb "lspci -n -s $QBDF" | awk '{print $3}')
  qvm-run -p --no-gui sys-usb "lspci -nn -s $QBDF"
  echo "vendor:device = $IDS; in dom0: lspci -nn -d $IDS"
  lspci -nn -d $IDS
  DBDF=$(lspci -n -d $IDS | awk '{print $1}')
  PATCHID="dom0:$(echo $DBDF | sed 's/^0000://' | tr : _)"
  echo "patched command: qvm-pci attach --persistent $T $PATCHID"
  qvm-pci attach --persistent $T $PATCHID; echo "rc=$?"; qvm-pci list $T
  qvm-pci detach $T $PATCHID 2>&1; echo "unassigned rc=$?"; qvm-pci list $T
}
echo "##### ARM 1: page as written"; page_method
echo "##### ARM 2: patched page"; patched_method
echo "##### ARM 3: page as written again (patch reverted)"; page_method
echo "### other mapping sources in dom0"; xl pci-list sys-usb 2>&1; xl pci-list sys-usb-dm 2>&1
for d in $(xl domid sys-usb) $(xl domid sys-usb-dm); do xenstore-ls -f /local/domain/0/backend/pci/$d 2>/dev/null | grep -E "/(dev|vdevfn|vdev)-0|num_devs" ; done


echo "##### page main flow: qvm-usb list / attach / detach"
qvm-prefs $T qrexec_timeout 600; qvm-prefs $T memory 600; qvm-prefs $T maxmem 0
qvm-usb
DEV=$(qvm-usb | awk '/46f4:0001|QEMU_USB_HARDDRIVE|HARDDRIVE/ {print $1; exit}')
echo "device id: $DEV"
qvm-start $T || true
qvm-usb attach $T $DEV; echo "attach rc=$?"
qvm-usb
qvm-run -p --no-gui $T 'lsusb; lsblk -o NAME,SIZE,TRAN' 2>&1
qvm-usb detach $T $DEV; echo "detach rc=$?"
qvm-usb
qvm-run -p --no-gui $T 'lsusb' 2>&1
qvm-shutdown --wait $T

