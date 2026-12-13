#!/bin/bash
# EXP-U18 S15: with the core-admin fix, detaching a device that has no driver bound in the guest (agent qubes.DetachPciDevice)
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
guest(){ for i in $(seq 1 30); do n=$(qvm-run -p -u root $1 'ls /sys/bus/pci/devices | wc -l' </dev/null); [ "${n:-0}" -gt 0 ] && break; sleep 1; done
  qvm-run -p -u root $1 'for d in /sys/bus/pci/devices/*; do [ -e "$d" ] || continue; b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
VM=e2e-u18-pv
qvm-start $VM 2>/dev/null; n=$(qvm-run -p -u root $VM 'ls /sys/bus/pci/devices | wc -l' </dev/null); echo "guest PCI devices: $n"
say "guest before; then unbind the driver of 0000:00:01.0 (eth1) by hand"
guest $VM
qvm-run -p -u root $VM 'echo 0000:00:01.0 > /sys/bus/pci/drivers/e1000e/unbind; ls -l /sys/bus/pci/devices/0000:00:01.0/driver 2>&1 | head -1' </dev/null
say "stock agent service (qubes-core-agent-linux main):"; qvm-run -p -u root $VM 'cat /etc/qubes-rpc/qubes.DetachPciDevice' </dev/null
qvm-device pci unassign --port $VM dom0:00_06.0; echo "unassign rc=$?"
T=$(date '+%F %T'); sleep 1
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"
sleep 2; journalctl -u qubesd --since "$T" --no-pager -o cat | grep -E 'Error|error|exit status|Logging error|Failed' | head -6
virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'
say "agent service that treats 'no driver bound' as nothing to do (in-guest copy, root volume is discarded at shutdown)"
qvm-run -p -u root $VM 'cat > /etc/qubes-rpc/qubes.DetachPciDevice <<"EOF"
#!/bin/sh
read -r dev
BDF=0000:$dev
[ -e "/sys/bus/pci/devices/$BDF/driver" ] || exit 0
echo "$BDF" > "/sys/bus/pci/devices/$BDF/driver/unbind"
EOF
cat /etc/qubes-rpc/qubes.DetachPciDevice' </dev/null
qvm-device pci detach $VM dom0:00_06.0; echo "detach rc=$?"; sleep 3
guest $VM; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'; qvm-device pci list $VM
say "restore: re-assign 06, restart the PV qube (also discards the in-guest service edit)"
qvm-device pci assign --port --required $VM dom0:00_06.0 -o no-strict-reset=True; qvm-shutdown --wait --force --timeout 180 $VM; qvm-start $VM; echo "restart rc=$?"; guest $VM
qvm-run -p -u root $VM 'grep -c "exit 0" /etc/qubes-rpc/qubes.DetachPciDevice' </dev/null | sed 's/^/edited service lines left after restart (0 = stock): /'
