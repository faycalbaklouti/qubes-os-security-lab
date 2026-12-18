#!/bin/bash
# Create halted AppVMs e2e-pqs-<from>..e2e-pqs-<to> (three digits) from the default template (dom0, as root).
# usage: add-qubes.sh <from> <to>
set -u
for i in $(seq -f %03g "$1" "$2"); do
    qvm-check -q "e2e-pqs-$i" 2> /dev/null || qvm-create --class AppVM --label gray "e2e-pqs-$i" || echo "create e2e-pqs-$i failed"
done
echo "ADD_QUBES_DONE qubes defined: $(qvm-ls --raw-list | wc -l)"
