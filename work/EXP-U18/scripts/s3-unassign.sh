#!/bin/bash
# EXP-U18 S3: does qvm-device pci unassign --port really drop the assignment? (prep.sh oddity)
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
P=/usr/lib/python3.13/site-packages/qubes
say "installed devices.py: unassign + AssignedCollection"
sed -n '/    async def unassign/,/^    def get_assigned_devices/p' $P/devices.py | head -50
sed -n '/^class AssignedCollection/,/^class /p' $P/devices.py | head -60
say "before: assignments of sys-net (qubes.xml + qubesd)"
grep -c 'backend-domain="dom0" id="00_0' /var/lib/qubes/qubes.xml
qvm-device pci list --assignments sys-net | grep -v attached
say "qvm-device pci unassign --port sys-net dom0:00_05.0"
qvm-device pci unassign --port sys-net dom0:00_05.0; echo "unassign rc=$?"
say "after: qubesd view and qubes.xml"
qvm-device pci list --assignments sys-net | grep -v attached
grep -n 'backend-domain="dom0" id="00_0' /var/lib/qubes/qubes.xml
