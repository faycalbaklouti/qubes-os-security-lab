#!/bin/bash
set -u
echo "## TAG=VU-POST-A2 start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "## waiting for sys-net qrexec and guest PV marker..."
for i in $(seq 1 120); do
  if [ -S /var/run/qubes/qrexec.sys-net ] && timeout 15 qvm-run -p -u root sys-net 'dmesg | grep -q "ver: guest PV"' 2>/dev/null; then
    echo "sys-net ready with guest PV after $((i*2))s"
    break
  fi
  sleep 2
done

echo
echo "================ 1. ARM 2 POST-REBOOT OBSERVATION ================"
bash /root/ver/vu-02-observe-lvm.sh ARM2-POST-REBOOT

echo
echo "================ 2. ARM 2 REGRESSIONS & GPG KEYS (vu-04) ================"
bash /root/ver/vu-04-regressions-and-keys.sh

echo
echo "================ 3. ARM 2 SECONDARY LVM POOL COLLISION CONTROL (vu-07) ================"
bash /root/ver/vu-07-secpool-collision.sh ARM2-VU07-SECPOOL

echo
echo "================ 4. ARM 2 IMPORT EDGE CASES: 2nd LUKS DISK, CUSTOM FILTER, COLLIDING qubes_dom0 (vu-06) ================"
bash /root/ver/vu-06-import-cases.sh

echo
echo "================ 5. ARM 3 REVERT TO OFFICIAL SIGNED 4.2.5-1 (vu-arm3-revert) ================"
bash /root/ver/vu-arm3-revert.sh

echo "VU-POST-A2 DONE $(date -u +%FT%TZ)"
