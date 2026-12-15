#!/bin/bash
# usage: 25-cases.sh <arm name> <full|short>
# Cases for the installed qubes-core-dom0; "full" adds the checks of
# behaviour that must stay the same.
. /root/e2e/w2d/common.sh
ARM=$1
MODE=${2:-full}
exec > >(tee $L/25-$ARM.log) 2>&1
ids
echo "=== ARM: $ARM ($(rpm -q qubes-core-dom0)) ==="
run qvm-tags $P-office-dvm list
rmqube $P-named-disp $P-mgmt-disp $P-mgmt-dvm $P-mgmt-child $P-mgmt $P-mgmt-gui
for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F"|" -v t=$P-office-dvm '$2==t{print $1}'); do rmqube $v; done
qvm-tags $P-plain del created-by-disp-backup-restore 2>/dev/null

echo "--- Case 1: named disposable from the restored disposable template ---"
mark
run qvm-create --class DispVM --template $P-office-dvm --label red $P-named-disp
run qvm-check $P-named-disp
run qvm-tags $P-named-disp list
jqubesd
rmqube $P-named-disp
for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F"|" -v t=$P-office-dvm '$2==t{print $1}'); do rmqube $v; done

echo "--- Case 2: qvm-run --dispvm on the restored disposable template ---"
mark
run timeout 600 qvm-run -p --no-gui --dispvm=$P-office-dvm 'echo ok'
sleep 5
jqubesd
for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F"|" -v t=$P-office-dvm '$2==t{print $1}'); do rmqube $v; done

echo "--- Case 3: admin.vm.CreateDisposable, tags of the new disposable ---"
mark
create_disposable_tags $P-office-dvm
jqubesd
for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F"|" -v t=$P-office-dvm '$2==t{print $1}'); do rmqube $v; done

echo "--- Case 4: qvm-tags add created-by-<removed qube> ---"
mark
run qvm-tags $P-plain list
run qvm-tags $P-plain add created-by-disp-backup-restore
run qvm-tags $P-plain list
jqubesd

if [ "$MODE" = full ]; then
    echo "--- Keep 1: a creator that exists still passes on its tag and GuiVM ---"
    mark
    run qvm-create --class AppVM --template fedora-44-xfce --label red $P-mgmt-gui
    run qvm-create --class AppVM --template fedora-44-xfce --label red $P-mgmt
    run qvm-features $P-mgmt tag-created-vm-with propagated-tag
    run qvm-features $P-mgmt set-created-guivm $P-mgmt-gui
    run qvm-create --class AppVM --template fedora-44-xfce --label red $P-mgmt-child
    run qvm-prefs $P-mgmt-child guivm
    run qvm-tags $P-mgmt-child add created-by-$P-mgmt
    run qvm-tags $P-mgmt-child list
    run qvm-prefs $P-mgmt-child guivm
    jqubesd

    echo "--- Keep 2: disposable of a template whose creator exists ---"
    mark
    run qvm-create --class AppVM --template fedora-44-xfce --label red $P-mgmt-dvm
    run qvm-prefs $P-mgmt-dvm template_for_dispvms True
    run qvm-tags $P-mgmt-dvm add created-by-$P-mgmt
    run qvm-create --class DispVM --template $P-mgmt-dvm --label red $P-mgmt-disp
    run qvm-tags $P-mgmt-disp list
    run qvm-prefs $P-mgmt-disp guivm
    jqubesd

    echo "--- Keep 3: ordinary tags, and a disposable of the default disposable template ---"
    mark
    run qvm-tags $P-plain add work-tag
    run qvm-tags $P-plain list
    run qvm-tags $P-plain del work-tag
    run timeout 600 qvm-run -p --no-gui --dispvm=default-dvm 'echo ok'
    sleep 5
    jqubesd
    rmqube $P-mgmt-disp $P-mgmt-dvm $P-mgmt-child $P-mgmt $P-mgmt-gui
fi
lsq
echo "=== $ARM done $(date -u +%FT%TZ) ==="
