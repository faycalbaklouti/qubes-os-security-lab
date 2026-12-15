#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
PT=${PFX}wstemplate18
PA=${PFX}wstemplate18-dvm
echo "=== PAIR $ARM: a template and an AppVM based on it whose names map to the same management DispVM name, in one qubesctl call (as whonix-workstation-18 and whonix-workstation-18-dvm do) ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
qvm-check -q $PT 2>/dev/null || run_cmd "qvm-clone fedora-44-xfce $PT && qvm-prefs $PT management_dispvm $MGMT && qvm-prefs $PT maxmem 1500"
qvm-check -q $PA 2>/dev/null || run_cmd "qvm-create --class AppVM --template $PT --label red $PA && qvm-prefs $PA netvm '' && qvm-prefs $PA vcpus 1 && qvm-prefs $PA maxmem 1500 && qvm-prefs $PA management_dispvm $MGMT"
run_cmd "echo disp-mgmt-$PT | cut -c1-31; echo disp-mgmt-$PA | cut -c1-31"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE $PT $PA"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$PT,$PA --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube|Removing volume private)|already exists'"
run_cmd "journalctl --since '$M' --no-pager -o cat | grep -E 'qubes\.VMRootShell.*$PFX' | head -20"
run_cmd "$ls_mgmt; $policy"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS $PT $PA"
echo SCRIPT_DONE pair-$ARM
