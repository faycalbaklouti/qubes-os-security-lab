#!/bin/bash
# EXP-U18 S2: why libxl cannot remove a PCI device from an HVM qube that has a stubdomain
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
VM=sys-net; SBDF=0000:00:06.0
X=$(xl domid $VM); S=$(xl domid $VM-dm); echo "domid $VM=$X $VM-dm=$S"
say "xenstore PCI backends that exist (dom0 backend/pci/<domid>)"
xenstore-ls /local/domain/0/backend/pci | grep -E '^[0-9]+ = ' ; for d in $(xenstore-list /local/domain/0/backend/pci); do echo "backend/pci/$d -> domain=$(xenstore-read /local/domain/0/backend/pci/$d/0/domain) frontend-id=$(xenstore-read /local/domain/0/backend/pci/$d/0/frontend-id) num_devs=$(xenstore-read /local/domain/0/backend/pci/$d/0/num_devs)"; done
say "xl pci-list $VM (libxl_device_pci_list on the HVM domid)"; xl pci-list $VM; echo "(rc=$?, $(xl pci-list $VM | wc -l) lines)"
say "xl pci-list $VM-dm"; xl pci-list $VM-dm
say "xl -vvv pci-detach $VM $SBDF  (libxl debug log)"
xl -vvv pci-detach $VM $SBDF 2>&1 | grep -v '^$' | tail -40; echo "xl pci-detach rc=${PIPESTATUS[0]}"
say "QMP traffic? libxl writes qmp debug lines when it talks to the device model; count them in the output above"
xl -vvv pci-detach $VM $SBDF 2>&1 | grep -ci 'qmp' | sed 's/^/qmp lines: /'
say "state afterwards: still in stubdom backend, still assigned in Xen, still in libvirt"
xl pci-list $VM-dm | grep -c "$SBDF" | sed 's/^/rows for the NIC in xl pci-list sys-net-dm: /'
xl pci-assignable-list | grep -c "$SBDF" | sed 's/^/rows for the NIC in xl pci-assignable-list (0 = still assigned to a domain): /'
virsh -c xen:/// dumpxml $VM | grep -c '<hostdev' | sed 's/^/hostdevs in live libvirt XML: /'
