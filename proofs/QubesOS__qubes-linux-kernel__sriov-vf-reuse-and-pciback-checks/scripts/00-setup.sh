#!/bin/bash
set -u
source /root/sriov-bed/lib.sh
LOG=$L/00-setup.log
exec > >(tee "$LOG") 2>&1

hdr
echo "=== 00-setup start ==="
qvm-pci unassign sys-net "$P_PF" 2>&1 || true

if [ -L /sys/bus/pci/devices/$PF/driver ]; then
  curdrv=$(basename "$(readlink /sys/bus/pci/devices/$PF/driver)")
  echo "PF current driver: $curdrv"
  if [ "$curdrv" = "pciback" ]; then
    echo "$PF" > /sys/bus/pci/drivers/pciback/unbind
    echo "$PF" > /sys/bus/pci/drivers/pciback/remove_slot 2>&1 || true
  fi
fi

modprobe igb
if [ ! -L /sys/bus/pci/devices/$PF/driver ]; then
  echo "$PF" > /sys/bus/pci/drivers/igb/bind
fi
echo "PF driver now: $(basename "$(readlink /sys/bus/pci/devices/$PF/driver)")"

echo 0 > /sys/bus/pci/devices/$PF/sriov_drivers_autoprobe
echo 2 > /sys/bus/pci/devices/$PF/sriov_numvfs
sleep 2

PFIF=$(pfif)
echo "PF interface: $PFIF"
ip link set "$PFIF" up
ip addr replace 192.0.2.1/24 dev "$PFIF"
sleep 1

echo "=== lspci ==="
lspci -nnD | grep -E '0000:00:03|0000:01:'
echo "=== sysfs sriov & reset ==="
for p in $PF $VF0 $VF1; do
  echo -n "$p driver=$(basename "$(readlink /sys/bus/pci/devices/$p/driver 2>/dev/null)" 2>/dev/null || echo none)"
  echo -n " reset_method=$(cat /sys/bus/pci/devices/$p/reset_method 2>/dev/null || echo none)"
  echo " reset_exists=$([ -e /sys/bus/pci/devices/$p/reset ] && echo yes || echo no)"
done
echo "sriov_totalvfs=$(cat /sys/bus/pci/devices/$PF/sriov_totalvfs) sriov_numvfs=$(cat /sys/bus/pci/devices/$PF/sriov_numvfs) autoprobe=$(cat /sys/bus/pci/devices/$PF/sriov_drivers_autoprobe)"

echo "=== qvm-pci list (01:*) ==="
qvm-pci list | grep -E '00_03\.0-00_'

echo "=== vm kernel igbvf module check ==="
ls /var/lib/qubes/vm-kernels/
for k in /var/lib/qubes/vm-kernels/*; do
  echo -n "$k: "
  zgrep -a igbvf "$k/modules.img" 2>/dev/null | head -1 | wc -c || true
done

snap "after-sriov-enable"

for q in tenant-a tenant-b; do
  if ! qvm-check --quiet "$q" 2>/dev/null; then
    qvm-create -t fedora-44-xfce -l red "$q"
  fi
  qvm-prefs "$q" virt_mode hvm
  qvm-prefs "$q" vcpus 1
  qvm-prefs "$q" memory 700
  qvm-prefs "$q" maxmem 0
  qvm-prefs "$q" netvm ''
  qvm-prefs "$q" qrexec_timeout 600
done
qvm-prefs tenant-b label blue

echo "=== qube prefs ==="
for q in tenant-a tenant-b; do
  echo "$q: virt_mode=$(qvm-prefs $q virt_mode) mem=$(qvm-prefs $q memory) maxmem=$(qvm-prefs $q maxmem) vcpus=$(qvm-prefs $q vcpus) netvm=$(qvm-prefs $q netvm) kernel=$(qvm-prefs $q kernel)"
done
echo "=== 00-setup done ==="
