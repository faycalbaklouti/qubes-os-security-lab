#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
echo "=== TEMPLATES ($ARM): a Fedora and a Debian template as targets, one at a time and both at once ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS $TPL_FEDORA $TPL_DEBIAN"
for t in $TPL_FEDORA $TPL_DEBIAN; do
  M=$(now)
  run_cmd "qubesctl --skip-dom0 --targets=$t --show-output test.ping"
  run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
  run_cmd "$ls_mgmt"
done
M=$(now)
run_cmd "qubesctl --skip-dom0 --max-concurrency 2 --targets=$TPL_FEDORA,$TPL_DEBIAN --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
run_cmd "$ls_mgmt; qvm-ls --raw-data --fields NAME,STATE,CLASS $TPL_FEDORA $TPL_DEBIAN"
echo SCRIPT_DONE templates-$ARM
