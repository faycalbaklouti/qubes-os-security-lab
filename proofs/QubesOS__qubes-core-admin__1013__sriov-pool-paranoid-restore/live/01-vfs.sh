#!/bin/bash
# Lab setup: hand the emulated SR-IOV NIC (QEMU igb, 82576) to its driver in dom0 and create two VFs.
. /root/sriov-test/lib.sh
exec > >(tee "$LOGS/01-vfs.log") 2>&1
ids

echo "=== free the NIC: in this lab sys-net holds it, and nothing in this test needs a network"
for q in sys-whonix sys-firewall sys-usb sys-net; do
  if qvm-check -q --running "$q" 2>/dev/null || qvm-check -q --paused "$q" 2>/dev/null; then
    run qvm-shutdown --wait --timeout 90 "$q" || run qvm-kill "$q"
  fi
done

echo "=== give the PF back to dom0 and bind it to igb"
# Xen keeps a device that a qube released in quarantine (DomIO); there igb gets no MSI-X and
# refuses SR-IOV. xl pci-assignable-remove takes it out of quarantine.
if [ -L "/sys/bus/pci/devices/$PF/driver" ]; then
  cur=$(basename "$(readlink "/sys/bus/pci/devices/$PF/driver")")
  echo "PF driver before: $cur"
  [ "$cur" = pciback ] || echo "$PF" > "/sys/bus/pci/drivers/$cur/unbind"
fi
run xl pci-assignable-add "$PF"
run xl pci-assignable-remove "$PF"
xl debug-keys Q
sleep 1
echo "Xen owner of the PF: $(xl dmesg | grep -F "$PF - " | tail -1)"
run modprobe igb
[ -L "/sys/bus/pci/devices/$PF/driver" ] || echo "$PF" > /sys/bus/pci/drivers/igb/bind
echo "PF driver now: $(basename "$(readlink "/sys/bus/pci/devices/$PF/driver")")"

echo "=== create two VFs, left without a driver in dom0"
pfif() { ls "/sys/bus/pci/devices/$PF/net" 2>/dev/null | head -1; }
for attempt in 1 2 3 4 5 6; do
  ip link set "$(pfif)" up
  sleep 2
  echo 0 > "/sys/bus/pci/devices/$PF/sriov_drivers_autoprobe"
  if echo 2 > "/sys/bus/pci/devices/$PF/sriov_numvfs"; then
    echo "sriov_numvfs written on attempt $attempt"
    break
  fi
  echo "(lab) attempt $attempt: igb refused sriov_numvfs; binding the driver again"
  dmesg | grep -E 'igb 0000:01:00.0: Using' | tail -1
  echo "$PF" > /sys/bus/pci/drivers/igb/unbind
  sleep 2
  echo "$PF" > /sys/bus/pci/drivers/igb/bind
  sleep 3
done
sleep 3
echo "sriov_totalvfs=$(cat /sys/bus/pci/devices/$PF/sriov_totalvfs) sriov_numvfs=$(cat /sys/bus/pci/devices/$PF/sriov_numvfs) sriov_drivers_autoprobe=$(cat /sys/bus/pci/devices/$PF/sriov_drivers_autoprobe)"
run lspci -nnD -s 01:
for vf in /sys/bus/pci/devices/$PF/virtfn*; do
  echo "$(basename "$vf") -> $(basename "$(readlink "$vf")") physfn=$(basename "$(readlink "$vf/physfn")") driver=$(basename "$(readlink "$vf/driver" 2>/dev/null)" 2>/dev/null)"
done
echo
vf_lines
run xl info free_memory
echo "=== 01-vfs done $(date -u +%FT%TZ)"
