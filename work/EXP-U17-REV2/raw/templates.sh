#!/bin/bash
# templates.sh LABEL: must-keep check 4 again, a Fedora and a Debian template, one at a time
. /root/completion-20261212/EXP-U17-REV2/lib.sh
ARM=$1
echo "=== TEMPLATES ($ARM): qubesctl on each template, one at a time ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
for t in fedora-44-xfce debian-13-xfce; do
  M=$(now)
  run_cmd "qubesctl --skip-dom0 --targets=$t --show-output test.ping"
  run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'"
  run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
done
echo SCRIPT_DONE templates-$ARM
