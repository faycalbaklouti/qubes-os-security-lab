#!/bin/bash
# REV-255-UKI R7: second LVM pool disk added after the option was generated; a qube on that pool must start after
# booting the patched unified image's initramfs and the patched hostonly initramfs
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; D0=$W/bin/d0.sh; A=$W/bin/arm.sh
S=$W/logs/arms-summary.txt
run() {
  bash $A "$1" "$2" "$3" "$4" > /dev/null 2>&1
  got=$(grep -o -E 'RESULT [A-Z0-9_]+' $W/logs/arm-$1.result | head -1 | cut -d' ' -f2)
  c=$W/logs/arm-$1-com1.log
  rd=$(tr -d '\r' < $c | grep -a -o -E 'Init\. ramdisk: [0-9a-f]+->[0-9a-f]+' | head -1 | sed -E 's/.*: ([0-9a-f]+)->([0-9a-f]+)/\1 \2/')
  rdsz=$( [ -n "$rd" ] && set -- $rd && echo $(( 0x$2 - 0x$1 )) )
  echo "$1 firmware=$2 testdisk=$3 expected=$5 got=$got [initrd_bytes=${rdsz:-?}] $( [ "$got" = "$5" ] && echo OK || echo MISMATCH )" | tee -a $S
}
d0() { echo "### dom0: $*" >> $W/logs/arms-dom0.txt; $D0 "$@" >> $W/logs/arms-dom0.txt 2>&1; }
until grep -q RUN_ARMS_DONE $S; do sleep 15; done
echo "## R7 start $(date -u +%FT%TZ)" | tee -a $S
d0 'qvm-pool add pool2 lvm_thin -o volume_group=qubes_pool2 -o thin_pool=pool2 && qvm-pool info pool2 | head -6'
d0 'qvm-remove -f e2e-rev255-pool2vm 2>&1 | tail -1; qvm-create -P pool2 --class AppVM --template fedora-44-xfce --label blue --property netvm="" --property memory=600 --property maxmem=600 e2e-rev255-pool2vm && qvm-prefs e2e-rev255-pool2vm qrexec_timeout 1800 && qvm-volume list e2e-rev255-pool2vm'
d0 'bash /root/r255/setarg.sh on && bash /root/r255/usenoho.sh patched && cat /etc/lvm/devices/system.devices && echo "== dracut --print-cmdline with the second pool disk present" && dracut --print-cmdline 2>&1'
run R7-noho-patched-pool2-qube bios 1 - DOM0_UP
d0 'vgs; lvs qubes_pool2; bash /root/r255/qubetest.sh e2e-rev255-pool2vm; qvm-volume list e2e-rev255-pool2vm'
d0 'bash /root/r255/swap.sh patched'
run R7-hostonly-patched-pool2-qube bios 1 - DOM0_UP
d0 'vgs; bash /root/r255/qubetest.sh e2e-rev255-pool2vm'
echo "## R7 end $(date -u +%FT%TZ)" | tee -a $S
echo R7_DONE | tee -a $S
