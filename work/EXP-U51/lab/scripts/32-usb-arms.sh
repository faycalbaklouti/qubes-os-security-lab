#!/bin/bash
exec 2>&1
echo "=== EXP-U51 32-usb-arms $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
T=e2e-exp-u51-usbtarget
qvm-prefs $T autostart False
echo "### target state (must stay halted): $(qvm-ls --raw-data -O state $T)"
echo "### dom0 view"; qvm-pci | grep -E "00_04.0|00_06.0"
inq() { timeout 300 qvm-run -p --no-gui sys-usb "$1"; }
page_arm() {
  inq 'lsusb' | grep -E "46f4:0001|root hub"
  BUS=$(inq 'lsusb' | awk '/46f4:0001/ {print $2+0}')
  LINK=$(inq "readlink /sys/bus/usb/devices/usb$BUS")
  echo "USB stick on bus $BUS; readlink /sys/bus/usb/devices/usb$BUS -> $LINK"
  X=${LINK#*/pci0000:00/0000:}; BDF=${X%/usb*}
  echo "page: text between /pci0000:00/0000: and /usb$BUS -> $BDF"
  ID="dom0:$(echo $BDF | tr : _)"
  echo "+ qvm-pci attach --persistent $T $ID"; qvm-pci attach --persistent $T $ID; echo "rc=$?"
  echo "assigned now:"; qvm-pci list $T
  echo "that dom0 address is:"; lspci -nn -s $BDF
  echo "+ qvm-device pci unassign $T $ID"; qvm-device pci unassign $T $ID; echo "rc=$?"; echo "assigned after unassign:"; qvm-pci list $T
}
patched_arm() {
  BUS=$(inq 'lsusb' | awk '/46f4:0001/ {print $2+0}')
  LINK=$(inq "readlink /sys/bus/usb/devices/usb$BUS")
  Q=${LINK%/usb*}; Q=${Q##*/}; Q=${Q#0000:}
  echo "readlink -> $LINK; address inside the USB qube: $Q"
  echo "+ (USB qube) lspci -n -s $Q"; inq "lspci -n -s $Q"
  IDS=$(inq "lspci -n -s $Q" | awk '{print $3}')
  echo "+ (dom0) lspci -nn -d $IDS"; lspci -nn -d $IDS
  N=$(lspci -n -d $IDS | wc -l); echo "matches in dom0: $N"
  D=$(lspci -n -d $IDS | awk '{print $1}'); ID="dom0:$(echo $D | tr : _)"
  echo "+ qvm-pci attach --persistent $T $ID"; qvm-pci attach --persistent $T $ID; echo "rc=$?"
  echo "assigned now:"; qvm-pci list $T
  echo "+ qvm-device pci unassign $T $ID"; qvm-device pci unassign $T $ID; echo "rc=$?"; echo "assigned after unassign:"; qvm-pci list $T
}
echo "##### ARM 1: page as written"; page_arm
echo "##### ARM 2: patched page (map the qube's address to dom0 by vendor:device ID)"; patched_arm
echo "##### ARM 3: page as written again"; page_arm
echo "### target state at the end: $(qvm-ls --raw-data -O state $T)"
echo "### mapping as libxl sees it"; xl pci-list sys-usb 2>&1

