#!/bin/bash
# EXP-U18 S4: unassign 00_06.0 too, restart sys-net, check that both NICs stay unassigned (prep.sh oddity), then give them to the throwaway PV qube
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
qvm-device pci unassign --port sys-net dom0:00_06.0; echo "unassign 06 rc=$?"
say "restart sys-net"
qvm-shutdown --wait --force --timeout 180 sys-net; echo "shutdown rc=$?"
qvm-start sys-net; echo "start rc=$?"; qvm-start sys-firewall 2>/dev/null
say "sys-net after restart: assignments and attached devices"
qvm-device pci list --assignments sys-net
grep -n 'backend-domain="dom0" id="00_0' /var/lib/qubes/qubes.xml
xl pci-list sys-net-dm
