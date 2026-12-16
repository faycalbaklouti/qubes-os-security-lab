#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
exec > "$d/logs/qubes.log" 2>&1
set -x
qvm-create --class AppVM --template "$T" --label black "$DVM"
qvm-prefs "$DVM" netvm ''
qvm-prefs "$DVM" template_for_dispvms True
for v in "$WK" "$LONG"; do
    qvm-create --class AppVM --template fedora-44-xfce --label red "$v"
    qvm-prefs "$v" netvm ''
    qvm-prefs "$v" management_dispvm "$DVM"
done
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep -E '^(e2e-u45a2-|disp-mgmt-)'
