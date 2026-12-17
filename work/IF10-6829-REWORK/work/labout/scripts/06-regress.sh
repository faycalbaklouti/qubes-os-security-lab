#!/bin/bash
# IF10-6829-REWORK must-keep-working list, part 1: netvm changes of running PV, PVH and PV-driver HVM qubes
TAG=${1:?tag}
. /root/completion-20261212/IF10-6829-REWORK/scripts/common.sh
L=$D/logs/regress-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
header regress-$TAG
qvm-start --skip-if-running $A $B
for VM in $BPV $APVH $HVMPV; do
  QUBES=$VM; load_ips $VM; n=${VM#$P-}
  echo "#### $VM ($(qvm-prefs $VM virt_mode))"
  qvm-shutdown --wait --timeout 120 $VM 2>/dev/null
  qvm-prefs $VM netvm $A
  start_retry $VM && echo "  $(ts) started, domid $(xl domid $VM)"
  if [ "$(qvm-prefs $VM virt_mode)" = hvm ]; then
    echo "  stubdomain device/vif: [$(xenstore-list /local/domain/$(xl domid $VM-dm)/device/vif 2>/dev/null | tr '\n' ' ')] (empty: the guest's PV driver unplugged the emulated card)"
    echo "  guest NICs: $(qvm-run -p -u root $VM 'for i in /sys/class/net/eth*; do echo -n "$(basename $i)=$(readlink $i/device/driver | sed s#.*/##) "; done' 2>/dev/null)"
  fi
  traffic $VM; sleep 3
  netstate $VM
  capture $n-1-netvm-fwa 15 $A $B
  echo "    curl http://<public-ip>/: $(curl_code $VM)"
  step qvm-prefs $VM netvm $B; sleep 5
  netstate $VM
  capture $n-2-after-netvm-fwb 15 $A $B
  echo "    curl http://<public-ip>/: $(curl_code $VM)"
  step qvm-prefs $VM netvm "''"; sleep 3
  netstate $VM
  capture $n-3-after-netvm-none 15 $A $B
  echo "    curl http://<public-ip>/: $(curl_code $VM)"
  step qvm-prefs $VM netvm $A; sleep 5
  netstate $VM
  capture $n-4-after-netvm-fwa 15 $A $B
  echo "    curl http://<public-ip>/: $(curl_code $VM)"
  qvm-shutdown --wait --timeout 120 $VM
  qvm-prefs --default $VM netvm
done
echo "== regress-$TAG end $(date -u +%FT%TZ)"
