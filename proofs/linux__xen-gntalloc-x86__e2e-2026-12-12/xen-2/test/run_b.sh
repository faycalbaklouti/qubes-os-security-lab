#!/bin/bash
# dom0 driver for patch (b): xen/gntalloc add_grefs() error path.
# usage: run_b.sh <kernel-dir-name> <label stock|patched> <big-count>
# Needs /root/e2e/GX-misc/gntalloc_test (static binary).
# The qube gets a 16-frame grant table (8192 refs, v1) through a per-qube
# libvirt template override with <controller type='xenbus' maxGrantFrames='16'/>.
set -u
K=$1 L=$2 BIG=$3 ROUNDS=${4:-40}
VM=e2e-gx-gnt
D=/root/e2e/GX-misc/b-$L
mkdir -p "$D"
exec > >(tee -a "$D/run.log") 2>&1
echo "== $(date -u +%FT%TZ) kernel=$K label=$L big=$BIG"

if ! qvm-check -q "$VM" 2>/dev/null; then
	qvm-create --class AppVM --template fedora-44-xfce --label red "$VM"
fi
qvm-shutdown --wait --timeout 60 "$VM" 2>/dev/null
qvm-prefs "$VM" vcpus 2
qvm-prefs "$VM" memory 1000
qvm-prefs "$VM" maxmem 0
qvm-prefs "$VM" netvm ''
qvm-prefs "$VM" kernel "$K"
qvm-prefs "$VM" kernelopts 'page_owner=on'
qvm-features "$VM" gui ''
qvm-prefs "$VM" | grep -E '^(virt_mode|vcpus|memory|maxmem|kernel|kernelopts|netvm) '
ls -l /etc/qubes/templates/libvirt/xen/by-name/$VM.xml && cat /etc/qubes/templates/libvirt/xen/by-name/$VM.xml
CON=/var/log/xen/console/guest-$VM.log

qvm-start "$VM" || exit 1
virsh -c xen:/// dumpxml "$VM" | grep -i xenbus
DOMID=$(xl domid "$VM")
echo "domid=$DOMID"
qvm-run --pass-io -u root "$VM" 'cat > /home/user/gntalloc_test; chmod +x /home/user/gntalloc_test' < /root/e2e/GX-misc/gntalloc_test

R() { qvm-run --pass-io -u root "$VM" "$1"; echo "[rc=$?]"; }

echo "-- regression: qrexec, boot state"
R 'echo qrexec-ok; uname -r; cat /proc/cmdline; systemctl is-system-running; modprobe xen_gntalloc; ls -l /dev/xen/gntalloc; cat /sys/module/xen_gntalloc/parameters/limit'
R 'dmesg | grep -iE "grant table|gnttab" | head -5'
echo "-- regression: allocate/use/free cycles that fit (default limit)"
R '/home/user/gntalloc_test cycle 16 20 0; /home/user/gntalloc_test cycle 512 4 0'

echo "-- test: request more refs than the grant table holds, then one ref"
cat > /tmp/gx-po.sh <<"EOF"
# Pages that add_grefs() took with alloc_page() and that are still allocated.
# Not counted: slab pages for the kzalloc()ed gref structs and grant-list pages
# from gnttab_expand()/grow_gnttab_list(), which have add_grefs() in their stack too.
po() { awk 'BEGIN{RS=""} /add_grefs/ && !/slab|grow_gnttab_list|gnttab_expand/ {n++} END{print n+0}' /sys/kernel/debug/page_owner; }
echo 20000 > /sys/module/xen_gntalloc/parameters/limit
echo "limit=$(cat /sys/module/xen_gntalloc/parameters/limit)"
echo scan > /sys/kernel/debug/kmemleak; echo clear > /sys/kernel/debug/kmemleak
B0=$(po); echo "add_grefs pages allocated before: $B0"
stuck=0
for r in $(seq 1 ROUNDS); do
	/home/user/gntalloc_test fail BIG 0 > /tmp/gx-r.txt 2>&1
	echo "round $r: $(grep -h "step1" /tmp/gx-r.txt | sed "s/.*step1 //") | $(grep -h "step3" /tmp/gx-r.txt | sed "s/.*step3 //") | add_grefs pages now: $(po)"
	if grep -q "step3.*REFUSED" /tmp/gx-r.txt; then stuck=$r; break; fi
done
B1=$(po); echo "add_grefs pages allocated after (all test fds closed): $B1 (delta $((B1 - B0)))"
if [ "$stuck" -gt 0 ]; then echo "RESULT: single-ref requests REFUSED after $stuck failed big requests"; else echo "RESULT: single-ref requests still SERVED after ROUNDS failed big requests"; fi
awk 'BEGIN{RS=""} /add_grefs/ && !/slab|grow_gnttab_list|gnttab_expand/ {print; print ""}' /sys/kernel/debug/page_owner > /home/user/po-after.txt
echo "--- first add_grefs page still allocated (page_owner record):"; awk 'BEGIN{RS=""} NR==1' /home/user/po-after.txt
echo scan > /sys/kernel/debug/kmemleak; sleep 6; echo scan > /sys/kernel/debug/kmemleak
echo "kmemleak reports: $(grep -c "^unreferenced" /sys/kernel/debug/kmemleak)"
echo "kernel warnings other than the two boot-time pgtable.h ones:"
dmesg | grep -E "BUG|WARNING: |KASAN|Bad page" | grep -v "pgtable.h:3[26][03]"
echo "max_grant_frames reached messages: $(dmesg | grep -c "max_grant_frames reached")"
EOF
sed -i "s/BIG/$BIG/; s/ROUNDS/$ROUNDS/g" /tmp/gx-po.sh
qvm-run --pass-io -u root "$VM" "cat > /home/user/po.sh" < /tmp/gx-po.sh
R 'bash /home/user/po.sh'
R 'cat /home/user/po-after.txt | head -40' > "$D/page_owner-after.txt"

echo "-- after the test: new qrexec call and a gntalloc cycle"
R 'echo qrexec-after-ok'
R '/home/user/gntalloc_test cycle 16 5 0'
R 'cat /sys/kernel/debug/kmemleak | head -60' > "$D/kmemleak.txt"
R 'dmesg' > "$D/dmesg.txt"

qvm-shutdown --wait --timeout 120 "$VM" || qvm-kill "$VM"
cp "$CON" "$D/console.log"
echo "== done $(date -u +%FT%TZ)"
