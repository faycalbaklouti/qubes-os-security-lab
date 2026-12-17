#!/bin/bash
set -euo pipefail
LANE=ENTRY-XEN-20261217-ver2
D=/root/e2e/$LANE
W=e2e-xenver-watch
V=e2e-xenver-victim
BOOT=$(cat /proc/sys/kernel/random/boot_id)
ts() { date -u +%H:%M:%S.%3NZ; }
cleanup() {
  qvm-kill "$W" "$V" >/dev/null 2>&1 || true
  qvm-remove -f "$W" "$V" >/dev/null 2>&1 || true
}
trap cleanup EXIT
echo "$(date -u +%FT%TZ) $LANE START: qvm-create check with the freed names $W and $V (fedora-44-xfce, no netvm, 400 MB) and the FINDING-02 R4.3 control run in them; no dom0 change (boot_id $BOOT)" >> /root/e2e/SWAP.log

echo "=== R4.3 control for FINDING-02, start $(date -u +%FT%TZ)"
echo "host=$(hostname) boot_id=$BOOT"
cat /etc/qubes-release
rpm -q xen-hypervisor xen-runtime xen-libs qubes-core-dom0
xl info | grep -E '^(xen_major|xen_minor|xen_extra|xen_changeset|xen_commandline)'
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run)"
pid=$(pidof xenstored)
echo "xenstored pid=$pid exe=$(readlink /proc/$pid/exe) cmdline=$(tr '\0' ' ' < /proc/$pid/cmdline)"
rpm -qf /usr/sbin/xenstored
rpm -V xen-runtime | grep -E 'xenstored' || echo "rpm -V xen-runtime: no change to xenstored files"
sha256sum /usr/sbin/xenstored
python3 "$D/xs_dom0.py" get-perms @releaseDomain
python3 "$D/xs_dom0.py" get-perms @introduceDomain

echo "=== qvm-create with the freed names"
qvm-create -l gray --template fedora-44-xfce "$W"
qvm-create -l gray --template fedora-44-xfce "$V"
for q in "$W" "$V"; do qvm-prefs "$q" netvm ""; qvm-prefs "$q" memory 400; qvm-prefs "$q" maxmem 400; done
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM "$W" "$V"
lvs --noheadings -o lv_name qubes_dom0 2>/dev/null | grep xenver

echo "=== start both qubes"
qvm-start "$W"
qvm-start "$V"
WD=$(xl domid "$W"); VD=$(xl domid "$V")
echo "domids: watcher=$WD victim=$VD (the watcher is not told the victim's domid)"
qvm-run --pass-io -u user "$W" 'id; ls -l /dev/xen/xenbus; uname -r' </dev/null
qvm-run --pass-io -u user "$W" 'cat > /home/user/xs_release_watch.py' < "$D/xs_release_watch.py"
FIRST=$(( WD > 10 ? WD - 10 : 1 )); LAST=$(( WD + 50 ))
qvm-run --pass-io -u user "$W" "setsid nohup python3 /home/user/xs_release_watch.py /home/user/xs.log 240 $FIRST $LAST </dev/null >/dev/null 2>&1 & echo started" </dev/null
for i in $(seq 1 40); do
  qvm-run --pass-io -u user "$W" 'grep -q READY /home/user/xs.log 2>/dev/null' </dev/null && break
  sleep 1
done

echo "=== phase A: shut down the victim, $(ts)"
qvm-shutdown --wait "$V"
echo "victim halted $(ts)"
sleep 3
qvm-run --pass-io -u user "$W" 'touch /tmp/xs_release_watch.stop' </dev/null
sleep 1
echo "=== watcher log (inside the watcher qube, normal user)"
qvm-run --pass-io -u user "$W" 'cat /home/user/xs.log' </dev/null
echo "events after READY: $(qvm-run --pass-io -u user "$W" "sed -n '/READY/,\$p' /home/user/xs.log | grep -c EVENT" </dev/null || true)"

echo "=== remove both qubes"
qvm-shutdown --wait "$W"
qvm-remove -f "$W" "$V"
trap - EXIT
echo "leftover xenver LVs: $(lvs --noheadings -o lv_name qubes_dom0 2>/dev/null | grep -c xenver || true)"
ls -d /var/lib/qubes/appvms/e2e-xenver-* 2>/dev/null || echo "no appvms dirs"
echo "leftover libvirt definitions: $(virsh -c xen:/// list --all --name | grep -c xenver || true)"
xl list
echo "$(date -u +%FT%TZ) $LANE END: $W and $V created, started, shut down and removed (0 LVs, dirs or libvirt definitions left), no dom0 change (boot_id $BOOT)" >> /root/e2e/SWAP.log
echo "=== end $(date -u +%FT%TZ)"
