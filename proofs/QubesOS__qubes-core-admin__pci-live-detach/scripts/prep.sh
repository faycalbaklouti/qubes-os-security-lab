#!/bin/bash
# EXP-U18 prep: free 00_05.0 and 00_06.0 from sys-net (private lab), create throwaway qubes
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
for d in 00_05.0 00_06.0; do qvm-device pci unassign --port sys-net dom0:$d; done
say "restart sys-net with 2 NICs"
qvm-shutdown --wait --force --timeout 180 sys-net; echo "shutdown rc=$?"
qvm-start sys-net; echo "start rc=$?"; qvm-start sys-firewall 2>/dev/null
qvm-device pci list sys-net
say "create throwaway qubes"
qvm-create --class AppVM --template fedora-44-xfce --label red -P varlibqubes e2e-u18-hvm 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red e2e-u18-hvm
qvm-prefs e2e-u18-hvm virt_mode hvm; qvm-prefs e2e-u18-hvm memory 1000; qvm-prefs e2e-u18-hvm maxmem 0; qvm-prefs e2e-u18-hvm netvm ''; qvm-prefs e2e-u18-hvm qrexec_timeout 600
qvm-create --class AppVM --template fedora-44-xfce --label red e2e-u18-pv
qvm-prefs e2e-u18-pv virt_mode pv; qvm-prefs e2e-u18-pv memory 1000; qvm-prefs e2e-u18-pv maxmem 0; qvm-prefs e2e-u18-pv netvm ''; qvm-prefs e2e-u18-pv qrexec_timeout 600
qvm-ls --raw-data --fields NAME,STATE,VIRT_MODE | grep -E "u18|sys-net"
