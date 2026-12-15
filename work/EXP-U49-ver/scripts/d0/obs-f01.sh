#!/bin/bash
TAG=${1:-obs}
SINCE=${2:-}
echo "=== OBS $TAG $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) zvol_open_timeout_ms=$(cat /sys/module/zfs/parameters/zvol_open_timeout_ms)"
sha256sum /usr/lib/udev/zvol_is_qubes_volume
tot=0; zero=0; probed=0
for d in /sys/class/block/zd*; do
  dn=/dev/$(basename $d); tot=$((tot+1))
  props=$(udevadm info --query=property --name=$dn 2>/dev/null)
  v=$(sed -n 's/^QUBES_IS_PART_OF_QVM_POOL=//p' <<<"$props")
  if [ "$v" != 1 ]; then
    zero=$((zero+1))
    ds=$(/usr/lib/udev/zvol_id $dn 2>&1)
    fs=$(sed -n 's/^ID_FS_TYPE=//p' <<<"$props"); lb=$(sed -n 's/^ID_FS_LABEL=//p' <<<"$props")
    [ -n "$fs" ] && probed=$((probed+1))
    echo "  $dn flag=[$v] dataset=$ds ID_FS_TYPE=[$fs] ID_FS_LABEL=[$lb] DM_UDEV_DISABLE_DISK_RULES_FLAG=[$(sed -n 's/^DM_UDEV_DISABLE_DISK_RULES_FLAG=//p' <<<"$props")]"
  fi
done
echo "SUMMARY $TAG: zd devices=$tot not-ignored(flag!=1)=$zero probed-by-blkid=$probed /dev/zvol-links=$(find /dev/zvol -type l 2>/dev/null | wc -l)"
echo "--- /dev/disk/by-label links into zvols:"
ls -l /dev/disk/by-label/ 2>/dev/null | grep -E 'zd[0-9]+' | awk '{print "  " $9 " -> " $11}' | head -20
echo "  count: $(ls -l /dev/disk/by-label/ 2>/dev/null | grep -c -E 'zd[0-9]+')"
echo "--- qvm-block ls dom0:zd entries: $(qvm-block ls 2>/dev/null | grep -c '^dom0:zd')"
qvm-block ls 2>/dev/null | grep '^dom0:zd' | head -8
echo "--- /proc/mdstat:"; grep -v '^Personalities\|^unused\|^$' /proc/mdstat || true
if [ -n "$SINCE" ]; then
  echo "--- journal since $SINCE: zvol_id failures and helper results"
  J=$(journalctl -q --since "$SINCE" --no-pager 2>/dev/null)
  grep -E "Unknown error 512|zvol_(id|is_qubes_volume) .*failed with exit code" <<<"$J" | sed 's/^/  /' | head -20
  echo "  zvol_id 'Unknown error 512' lines: $(grep -c 'Unknown error 512' <<<"$J")"
  echo "  helper or zvol_id runs that failed: $(grep -c -E "zvol_(id|is_qubes_volume) .*failed with exit code" <<<"$J")"
  echo "  helper printed 1: $(grep -c "zvol_is_qubes_volume /dev/zd[0-9]*'(out) '1'" <<<"$J")   helper printed 0: $(grep -c "zvol_is_qubes_volume /dev/zd[0-9]*'(out) '0'" <<<"$J")"
fi
