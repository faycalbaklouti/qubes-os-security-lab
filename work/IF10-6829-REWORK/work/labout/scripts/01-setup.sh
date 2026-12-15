#!/bin/bash
# IF10-6829-REWORK: prepare the private lab and create the throwaway qubes for qubes-issues#6829
. /root/completion-20261212/IF10-6829-REWORK/scripts/common.sh
L=$D/logs; mkdir -p $L
exec > >(tee -a $L/01-setup.log) 2>&1
header 01-setup
rpm -q kernel-qubes-vm qubes-core-dom0-linux; uname -r; echo "default_kernel=$(qubes-prefs default_kernel)"
echo "lab only: stop the qubes the tests don't need, to free memory"
qvm-shutdown --wait --timeout 180 sys-usb sys-whonix
for q in $A $B; do
  qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red \
    --prop provides_network=True --prop netvm=sys-net --prop memory=500 --prop maxmem=800 --prop vcpus=1 $q
done
qvm-check -q $HVM 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label orange \
  --prop virt_mode=hvm --prop memory=1200 --prop maxmem=1200 --prop vcpus=2 $HVM
case "$(qvm-prefs $HVM kernelopts)" in
  *module_blacklist=xen_netfront*) ;;
  *) qvm-prefs $HVM kernelopts "$(qvm-prefs $HVM kernelopts) xen_emul_unplug=ide-disks module_blacklist=xen_netfront" ;;
esac
qvm-check -q $HVMPV 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label yellow \
  --prop virt_mode=hvm --prop memory=1000 --prop maxmem=1000 --prop vcpus=1 $HVMPV
qvm-check -q $APVH 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label green \
  --prop memory=400 --prop maxmem=600 --prop vcpus=1 $APVH
qvm-check -q $BPV 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label green \
  --prop virt_mode=pv --prop memory=400 --prop maxmem=600 --prop vcpus=1 $BPV
qvm-check -q $ZPVH 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label green \
  --prop memory=400 --prop maxmem=600 --prop vcpus=1 $ZPVH
for q in $A $B $HVM $HVMPV $APVH $BPV $ZPVH; do qvm-prefs $q qrexec_timeout 600; done
for q in $A $B $HVM $HVMPV $APVH $BPV $ZPVH; do
  echo "-- $q: $(qvm-prefs $q | grep -E '^(virt_mode|kernelopts|netvm|ip|memory) ' | tr -s ' ' | tr '\n' ';')"
done
echo "default_netvm=$(qubes-prefs default_netvm) updatevm=$(qubes-prefs updatevm) clockvm=$(qubes-prefs clockvm)"
xl list
echo "== 01-setup end $(date -u +%FT%TZ)"
