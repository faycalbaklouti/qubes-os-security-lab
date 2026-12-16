#!/bin/bash
# sys-net writes a volume group that is also named qubes_dom0 onto its volatile volume; a user then starts and
# creates qubes. Nothing here touches the devices file or LVM's hints by hand.
set -u
T=/root/t
. $T/lib.sh
TPL=$(qubes-prefs default_template); START=$(date '+%F %T')
try() {  # <label>
    timeout 600 qvm-start test-old > /tmp/t-op.out 2>&1; echo "   $1: start of an existing qube rc=$?"
    grep -v '^$' /tmp/t-op.out | tail -2 | cut -c1-220 | sed 's/^/      | /'
    qvm-shutdown --wait --timeout 120 test-old >/dev/null 2>&1 || qvm-kill test-old >/dev/null 2>&1
    qvm-create --class AppVM --template "$TPL" --label blue --prop netvm= test-new > /tmp/t-op.out 2>&1; echo "   $1: creating a qube rc=$?"
    grep -v '^$' /tmp/t-op.out | tail -2 | cut -c1-220 | sed 's/^/      | /'
    qvm-remove -f test-new >/dev/null 2>&1
    return 0
}
lvmstate() {
    echo "   vgs in dom0:"; vgs -o vg_name,vg_uuid,pv_count 2>&1 | sed 's/^/      /'
    echo "   devices in LVM's hints: $(grep '^scan:' /run/lvm/hints 2>/dev/null | cut -d' ' -f1 | sed 's/^scan://' | paste -sd' ')"
}
echo "## name collision start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
echo "devices file:"; devfile
qvm-create --class AppVM --template "$TPL" --label blue --prop netvm= --prop memory=500 --prop maxmem=500 test-old; echo "create test-old rc=$?"
echo "=== A: before sys-net writes anything new"
lvmstate; try "before"
echo "=== B: sys-net writes a volume group named qubes_dom0 onto its volatile volume"
timeout 120 qvm-run -p -u root sys-net 'cat > /tmp/vg-dom0.img && dd if=/tmp/vg-dom0.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo written' < $T/vg-qubes_dom0.img 2>&1 | sed 's/^/   | /'
lvmstate
try "first attempt"; try "second attempt"; try "third attempt"
lvmstate
echo "   LVM lines in the journal of qubesd: $(journalctl -u qubesd --since "$START" --no-pager 2>/dev/null | grep -ciE 'multiple vgs|same name')"
journalctl -u qubesd --since "$START" --no-pager 2>/dev/null | grep -iE 'multiple vgs|same name' | tail -2 | cut -c1-240 | sed 's/^/      | /'
echo "=== C: sys-net writes its first volume group back"
timeout 120 qvm-run -p -u root sys-net 'dd if=/rw/hdr/pv.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo written' 2>&1 | sed 's/^/   | /'
try "after the first group is back"; try "once more"
lvmstate
qvm-remove -f test-old; echo "remove test-old rc=$?"
echo "COLLISION DONE $(date -u +%FT%TZ)"
