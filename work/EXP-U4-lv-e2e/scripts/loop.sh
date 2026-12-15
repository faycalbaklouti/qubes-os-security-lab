#!/bin/bash
# N cycles: start qube with the NIC, failed live detach through libvirt, qvm-shutdown; watch virtxend
VM=e2e-u4lv-pci; N=${1:-4}
echo "<hostdev mode='subsystem' type='pci' managed='yes'><source><address domain='0x0000' bus='0x00' slot='0x05' function='0x0'/></source></hostdev>" > /tmp/u4lv-hd.xml
rpm -q libvirt-daemon-driver-libxl; sha256sum /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so
ls /etc/systemd/system/virtxend.service.d 2>/dev/null
P0=$(systemctl show -p MainPID --value virtxend); echo "virtxend start pid=$P0"
for i in $(seq 1 $N); do
  qvm-check -q --running $VM || qvm-start $VM >/dev/null
  B=$(virsh -c xen:/// dumpxml $VM | grep -c "<hostdev")
  E=$(virsh -c xen:/// detach-device $VM /tmp/u4lv-hd.xml --live 2>&1 | grep -o "libxenlight failed.*\|Device detached.*")
  A=$(virsh -c xen:/// dumpxml $VM | grep -c "<hostdev")
  G=$(qvm-run -p -u root $VM 'lspci -n | grep -c 8086:10d3' </dev/null)
  qvm-shutdown --wait --timeout 120 $VM >/dev/null 2>&1; R=$?
  sleep 4
  P=$(systemctl show -p MainPID --value virtxend); NR=$(systemctl show -p NRestarts --value virtxend)
  echo "cycle $i: hostdevs before=$B detach='$E' hostdevs after=$A nic-in-qube=$G shutdown-rc=$R virtxend pid=$P NRestarts=$NR"
done
journalctl -u virtxend --since "-$((N*2+2))min" --no-pager -o cat | grep -v -E "^(libvirt version|hostname)" | grep -v "Unit process\|left-over\|unclean" | tail -12
coredumpctl list virtxend --no-pager --since "-$((N*2+2))min" 2>&1 | tail -4
rm -f /tmp/u4lv-hd.xml
