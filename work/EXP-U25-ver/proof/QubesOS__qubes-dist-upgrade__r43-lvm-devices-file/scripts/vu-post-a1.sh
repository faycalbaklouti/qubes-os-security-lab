#!/bin/bash
set -u
echo "## TAG=VU-POST-A1 start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "## waiting for sys-net qrexec and guest PV marker..."
for i in $(seq 1 120); do
  if [ -S /var/run/qubes/qrexec.sys-net ] && timeout 15 qvm-run -p -u root sys-net 'dmesg | grep -q "ver: guest PV"' 2>/dev/null; then
    echo "sys-net ready with guest PV after $((i*2))s"
    break
  fi
  sleep 2
done

echo
echo "================ 1. ARM 1 POST-REBOOT OBSERVATION ================"
bash /root/ver/vu-02-observe-lvm.sh ARM1-POST-REBOOT

echo
echo "================ 1b. POST-REBOOT HINTS & LVS DIAGNOSTIC ================"
echo "-- lvmdevices --check --"
lvmdevices --check 2>&1; echo "lvmdevices --check rc=$?"
echo "-- /run/lvm/hints before --"
cat /run/lvm/hints 2>&1 || echo "(no hints)"
echo "-- lvs normal (no --nohints) --"
lvm lvs --noheadings -o vg_name,lv_name,lv_attr 2>&1 | grep -v 'qubes_dom0' || echo "(no non-dom0 LV with default hints)"
echo "-- lvs --nohints --"
lvm lvs --nohints --noheadings -o vg_name,lv_name,lv_attr 2>&1 | grep -v 'qubes_dom0' || echo "(no non-dom0 LV even with --nohints)"
echo "-- pvs without --nohints --"
pvs -o pv_name,vg_name,pv_uuid 2>&1
echo "-- vgs without --nohints --"
vgs -o vg_name,vg_uuid,pv_count,lv_count 2>&1
echo "-- /run/lvm/hints after --"
cat /run/lvm/hints 2>&1 || echo "(no hints)"

echo
echo "================ 2. ARM 1 DUPLICATE qubes_dom0 VG TEST (vu-03) ================"
bash /root/ver/vu-03-dupl-vg-test.sh

echo
echo "================ 3. ARM 1 SECONDARY LVM POOL COLLISION TEST (vu-07) ================"
bash /root/ver/vu-07-secpool-collision.sh ARM1-VU07-SECPOOL

echo
echo "================ 4. ARM 1 RPM GPG KEYS (EXP-U25-05) ================"
rpm -qa gpg-pubkey* --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n' | sort

echo "VU-POST-A1 DONE $(date -u +%FT%TZ)"
