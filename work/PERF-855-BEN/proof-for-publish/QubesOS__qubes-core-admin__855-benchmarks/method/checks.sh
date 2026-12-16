#!/bin/bash
# Functional checks of the device listing on the installed package, recorded for a diff between arms.
# usage: checks.sh <label>
set -u
D=/root/e2e/PERF-855-BEN
LABEL=$1
O=$D/results/checks-$LABEL
mkdir -p "$O"
BACK=e2e-p855-back
FRONT=e2e-p855-f5
echo "== checks $LABEL $(date -u +%FT%TZ) installed=$(rpm -q qubes-core-dom0)"
qvm-block ls > "$O/qvm-block-ls.txt" 2>&1
qvm-pci ls > "$O/qvm-pci-ls.txt" 2>&1
qvm-usb ls > "$O/qvm-usb-ls.txt" 2>&1
qvm-block ls --assignments > "$O/qvm-block-ls-assignments.txt" 2>&1
for q in $(qvm-ls --running --raw-list); do
    qubesd-query -e dom0 admin.vm.device.block.Attached "$q" 2>&1 | sed "s/^/$q: /"
done > "$O/api-block-attached.txt"
qubesd-query -e dom0 admin.vm.device.block.Available $BACK > "$O/api-block-available-back.txt" 2>&1
qubesd-query -e dom0 admin.vm.device.block.Available dom0 > "$O/api-block-available-dom0.txt" 2>&1
qubesd-query -e dom0 admin.vm.device.pci.Available dom0 | sort > "$O/api-pci-available-dom0.txt" 2>&1
for q in $(qvm-ls --running --raw-list); do
    qubesd-query -e dom0 admin.vm.device.pci.Attached "$q" 2>&1 | sed "s/^/$q: /"
done > "$O/api-pci-attached.txt"

echo "-- attach, list, detach, list (spare device $BACK:loop5 -> $FRONT)"
{
    qvm-block attach $FRONT $BACK:loop5 && echo "attach: ok"
    qvm-block ls | grep "$BACK:loop5"
    qvm-run -u root -p $FRONT "ls -l /dev/xvdi" 2>&1
    qvm-block attach $FRONT $BACK:loop5 2>&1 | sed 's/^/second attach: /'
    qvm-block detach $FRONT $BACK:loop5 && echo "detach: ok"
    qvm-block ls | grep "$BACK:loop5"
    qvm-run -u root -p $FRONT "ls -l /dev/xvdi" 2>&1 | sed 's/^/after detach: /'
} > "$O/attach-detach.txt" 2>&1
cat "$O/attach-detach.txt"

echo "-- attachment made outside qubesd, through libvirt (virsh attach-disk of dom0 loop12 to $FRONT as xvdk)"
{
    virsh -c xen:/// attach-disk $FRONT /dev/loop12 xvdk 2>&1
    sleep 1
    qvm-block ls | grep -E "dom0:loop12"
    qubesd-query -e dom0 admin.vm.device.block.Attached $FRONT 2>&1
    virsh -c xen:/// detach-disk $FRONT xvdk 2>&1
    sleep 1
    qvm-block ls | grep -E "dom0:loop12"
} > "$O/virsh-attach.txt" 2>&1
cat "$O/virsh-attach.txt"

echo "-- backend shutdown detaches its devices from the frontends"
{
    qvm-block ls | grep "$BACK:loop0"
    qvm-shutdown --wait --timeout 90 $BACK && echo "backend halted"
    sleep 2
    qvm-block ls | grep -c "$BACK:" | sed 's/^/devices of the halted backend listed: /'
    qubesd-query -e dom0 admin.vm.device.block.Attached e2e-p855-f1 2>&1 | sed 's/^/f1 attached: /'
    qvm-start $BACK && echo "backend started again"
    sleep 5
    qvm-run -u root -p $BACK "for i in 1 2 3 4 5 6; do losetup -f /rw/p855/disk\$i.img; done; losetup -a | wc -l"
    sleep 3
    qvm-block ls | grep -c "$BACK:" | sed 's/^/devices of the restarted backend listed: /'
} > "$O/backend-shutdown.txt" 2>&1
cat "$O/backend-shutdown.txt"
bash $D/setup.sh > "$O/re-setup.txt" 2>&1
qvm-block ls > "$O/qvm-block-ls-after.txt" 2>&1
echo "-- qubesd journal errors since 10 minutes:"
journalctl -u qubesd --since '-10min' --no-pager -o cat | grep -iE 'error|traceback|exception' | tail -5 | tee "$O/journal-errors.txt"
echo "== checks $LABEL end $(date -u +%FT%TZ)"
