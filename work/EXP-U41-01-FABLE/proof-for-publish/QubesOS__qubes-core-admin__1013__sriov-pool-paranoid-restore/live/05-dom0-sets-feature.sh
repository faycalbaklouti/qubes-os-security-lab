#!/bin/bash
# Normal use with the check installed: the user sets sriov-pool in dom0 and disposables still get a VF.
. /root/sriov-test/lib.sh
exec > >(tee "$LOGS/run-dom0-sets-feature.log") 2>&1
ids
echo "=== sriov-pool set from dom0 on the restored template"
run qvm-features "$TPL" sriov-pool
run qvm-features "$TPL" sriov-pool "$VF_ID"
run qvm-features "$TPL" sriov-pool
create_disposable || { echo "RESULT[dom0-sets-feature]: no disposable"; exit 1; }
show_assignments "$DISP"
N=$(assigned_pci_count "$DISP")
echo "RESULT[dom0-sets-feature]: PCI devices assigned to the new disposable: $N"
run qvm-remove -f "$DISP"
run qvm-features --unset "$TPL" sriov-pool
vf_lines
echo "=== done $(date -u +%FT%TZ)"
