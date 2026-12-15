#!/bin/sh
# Runs in dom0: builder-tpl with the builder's dependency lists, the builder qube and the disposable template.
set -e
L=/root/completion-20261212/RESUBMIT-CODE-builderv2
cd "$L"
sh dom0-setup.sh
for f in dependencies-fedora-qubes-executor.txt dependencies-fedora.txt; do
    qvm-run -q -p -u root builder-tpl "cat > /tmp/$f" < "$f"
done
qvm-run -q -p -u root builder-tpl 'sh -s' < tpl-setup.sh
qvm-shutdown --wait --timeout 300 builder-tpl
qvm-run -q -p -u root qubes-builder-dvm 'sh -s' < dvm-setup.sh
qvm-shutdown --wait --timeout 300 qubes-builder-dvm
lvs --units g -o lv_name,lv_size,data_percent qubes_dom0/vm-pool 2>/dev/null | tail -1
echo SETUP-ALL-OK
