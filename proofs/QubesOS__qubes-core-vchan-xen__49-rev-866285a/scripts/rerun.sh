#!/bin/bash
# Second pass on the final tree: rebuild the pr, prrfc and rev templates with the
# new RPMs, then run the dom0 pr arm and the pr, prrfc and rev VM arms again.
set -u
D=/root/e2e/RV3V49
S=$D/stage
cd "$D"
mkdir -p logs/pass1
mv logs/dom0-pr.log logs/dom0-rev.log logs/vm-pr.log logs/vm-prrfc.log logs/vm-rev.log logs/pass1/ 2>/dev/null
echo "=== rerun start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
source <(sed -n '/^mk_tpl() {/,/^}/p' setup.sh)
mk_tpl rv3v49-tpr qubes-libvchan-xen-4.2.8-1.fc44.rv3pr.x86_64.rpm
mk_tpl rv3v49-tprrfc qubes-libvchan-xen-4.2.8-1.fc44.rv3prrfc.x86_64.rpm
mk_tpl rv3v49-trev qubes-libvchan-xen-4.2.8-1.fc44.rv3rev.x86_64.rpm
source <(sed -n '/^swap() {/,/^}/p' run-all.sh)
for arm in pr rev; do
  swap "qubes-libvchan-xen-4.2.8-1.fc41.rv3$arm.x86_64.rpm" "pass2 arm=$arm"
  ./run-dom0-arm.sh "$arm"
  swap qubes-libvchan-xen-4.2.8-1.fc41.x86_64.rpm "pass2 restore stock after arm=$arm"
  rpm -V qubes-libvchan-xen && echo "dom0 rpm -V clean after restore"
done
for arm in pr prrfc rev; do
  ./run-vm-arm.sh "$arm"
done
echo "RUN_ALL_DONE pass2 $(date -u +%FT%TZ)"
