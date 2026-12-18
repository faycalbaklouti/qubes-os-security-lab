#!/bin/bash
# dom0: remove test-inst-* qubes that an interrupted integration test left,
# the way the harness's remove_test_vms() does in its last steps: destroy
# and undefine the libvirt domains, remove their LVM volumes and folders,
# and the test's copy of qubes.xml. The real qubes.xml never lists them.
set -u
LANE=gnttab-integ
BID=$(cat /proc/sys/kernel/random/boot_id)
systemctl is-active -q gnttab-integ-lock || { echo NO_LOCK; exit 1; }
pgrep -f 'e2e_run.py|qubes.tests.run' > /dev/null && { echo TEST_RUNNING; exit 1; }
DOMS=$(virsh -c xen:/// list --all --name | grep '^test-inst-')
for d in $DOMS; do
    virsh -c xen:/// destroy "$d" 2> /dev/null
    virsh -c xen:/// undefine "$d"
done
sleep 2
LVS=$(lvs --noheadings -o vg_name,lv_name 2> /dev/null | awk '$2 ~ /^vm-test-inst-/ {print $1 "/" $2}')
[ -n "$LVS" ] && lvremove -f $LVS
rm -rf /var/lib/qubes/appvms/test-inst-*
rm -f /var/lib/qubes/qubes-test.xml
LEFT="domains $(xl list | grep -c test-inst), libvirt $(virsh -c xen:/// list --all --name | grep -c test-inst), volumes $(lvs --noheadings -o lv_name 2> /dev/null | grep -c test-inst), folders $(ls -d /var/lib/qubes/appvms/test-inst-* 2> /dev/null | wc -l), qubesdb or qrexec daemons $(pgrep -fc 'qubesdb-daemon [0-9]+ test-inst|qrexec-daemon.* test-inst'), in qubes.xml $(qvm-ls --raw-data --fields NAME | grep -c test-inst)"
echo "$(date -u +%FT%TZ) $LANE NOTE: removed test-inst qubes left by an interrupted test run ($(echo $DOMS | tr '\n' ' ')): libvirt destroy and undefine, lvremove of their volumes, their folders and /var/lib/qubes/qubes-test.xml; left: $LEFT (boot_id $BID)" >> /root/e2e/SWAP.log
echo "removed: $DOMS"
echo "left: $LEFT"
