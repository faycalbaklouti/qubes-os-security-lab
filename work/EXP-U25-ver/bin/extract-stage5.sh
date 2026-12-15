#!/bin/bash
# EXP-U25-ver: cut the "Creating LVM devices cache" code out of the official and the patched qubes-dist-upgrade packages, verbatim.
set -euo pipefail
W=/srv/qubes-lab/runs/EXP-U25-ver
mkdir -p $W/work/s5 && cd $W/work/s5 && rm -rf off pat && mkdir off pat
(cd off && rpm2cpio $W/build/official/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm | cpio -idm --quiet)
(cd pat && rpm2cpio $W/build/patched/qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch.rpm | cpio -idm --quiet)
S=usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
sha256sum off/$S pat/$S
{ echo '# verbatim from qubes-dist-upgrade-4.2.5-1.fc41 (official), stage 5'; awk '/STAGE 5\) Creating LVM devices cache/{f=1;next} /STAGE 5\) Updating PCI device IDs/{f=0} f' off/$S; } > $W/bin/stage5-stock.sh
{ echo '# verbatim from qubes-dist-upgrade-4.2.5-1.1.u25ver (patched)'; grep -E '^r42_lvm_filter=' pat/$S; sed -n '/^import_lvm_devices() {/,/^}/p' pat/$S; echo 'import_lvm_devices'; } > $W/bin/stage5-patched.sh
echo "=== stage5-stock.sh ==="; cat $W/bin/stage5-stock.sh
echo "=== stage5-patched.sh ==="; cat $W/bin/stage5-patched.sh
echo "=== full diff official vs patched script ==="; diff -u off/$S pat/$S || true
echo "EXTRACT_DONE"
