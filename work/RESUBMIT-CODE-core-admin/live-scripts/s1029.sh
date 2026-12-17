#!/bin/bash
# QubesOS/qubes-core-admin#1029 live runs: repro (the issue's scenario), regress (running qubes still switch), default (default_netvm changes)
WHAT=${1:?setup|repro|regress|default}; TAG=${2:-x}; PARTS=${PARTS:-1 2 3}
. /root/completion-20261212/RESUBMIT-CODE-core-admin/common6829.sh
L=$D/logs/s1029-$WHAT-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
header "$WHAT-$TAG"
case $WHAT in
setup)
  for q in $A $B; do
    qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template $T --label red \
      --prop provides_network=True --prop netvm=sys-net --prop memory=500 --prop maxmem=800 --prop vcpus=1 $q
  done
  qvm-check -q $HVM 2>/dev/null || qvm-create --class AppVM --template $T --label orange \
    --prop virt_mode=hvm --prop memory=1200 --prop maxmem=1200 --prop vcpus=2 $HVM
  case "$(qvm-prefs $HVM kernelopts)" in
    *module_blacklist=xen_netfront*) ;;
    *) qvm-prefs $HVM kernelopts "$(qvm-prefs $HVM kernelopts) xen_emul_unplug=ide-disks module_blacklist=xen_netfront" ;;
  esac
  qvm-check -q $HVMPV 2>/dev/null || qvm-create --class AppVM --template $T --label yellow \
    --prop virt_mode=hvm --prop memory=1000 --prop maxmem=1000 --prop vcpus=1 $HVMPV
  qvm-check -q $APVH 2>/dev/null || qvm-create --class AppVM --template $T --label green --prop memory=400 --prop maxmem=600 --prop vcpus=1 $APVH
  qvm-check -q $BPV 2>/dev/null || qvm-create --class AppVM --template $T --label green --prop virt_mode=pv --prop memory=400 --prop maxmem=600 --prop vcpus=1 $BPV
  qvm-check -q $ZPVH 2>/dev/null || qvm-create --class AppVM --template $T --label green --prop memory=400 --prop maxmem=600 --prop vcpus=1 $ZPVH
  for q in $A $B $HVM $HVMPV $APVH $BPV $ZPVH; do qvm-prefs $q qrexec_timeout 600; done
  for q in $A $B $HVM $HVMPV $APVH $BPV $ZPVH; do
    echo "-- $q: $(qvm-prefs $q | grep -E '^(virt_mode|kernelopts|netvm|ip|memory) ' | tr -s ' ' | tr '\n' ';')"
  done
  echo "default_netvm=$(qubes-prefs default_netvm)"; xl list
  ;;
repro)
  QUBES=$HVM; load_ips $HVM
  qvm-shutdown --wait --timeout 120 $HVM 2>/dev/null
  qvm-prefs $HVM netvm $A
  qvm-start --skip-if-running $A $B
  start_hvm $HVM
  netstate $HVM
  echo "  stubdomain device/vif: [$(xenstore-list /local/domain/$(xl domid $HVM-dm)/device/vif 2>/dev/null | tr '\n' ' ')]"
  capture 1-netvm-fwa 20 $A $B
  step qvm-prefs $HVM netvm $B
  netstate $HVM
  capture 2-after-netvm-fwb 20 $A $B
  step qvm-prefs $HVM netvm "''"
  netstate $HVM
  capture 3-after-netvm-none 20 $A $B
  echo "  $(hm) guest: last results of its traffic loop"
  qvm-run -p -u root $HVM 'tail -3 /root/traffic.log' 2>&1 | sed 's/^/    guest: /'
  echo "#### $(hm) netvm change while the HVM is halted"
  qvm-shutdown --wait --timeout 120 $HVM && echo "  $(hm) $HVM halted"
  step qvm-prefs $HVM netvm $B
  start_hvm $HVM
  netstate $HVM
  capture 4-restarted-on-fwb 20 $A $B
  qvm-shutdown --wait --timeout 120 $HVM
  qvm-prefs $HVM netvm $A
  ;;
regress)
  qvm-start --skip-if-running $A $B
  for VM in $BPV $APVH $HVMPV; do
    QUBES=$VM; load_ips $VM; n=${VM#$P-}
    echo "#### $VM ($(qvm-prefs $VM virt_mode))"
    qvm-shutdown --wait --timeout 120 $VM 2>/dev/null
    qvm-prefs $VM netvm $A
    start_retry $VM && echo "  $(hm) started, domid $(xl domid $VM)"
    if [ "$(qvm-prefs $VM virt_mode)" = hvm ]; then
      echo "  stubdomain device/vif: [$(xenstore-list /local/domain/$(xl domid $VM-dm)/device/vif 2>/dev/null | tr '\n' ' ')] (empty: the guest's PV driver unplugged the emulated card)"
    fi
    traffic $VM; sleep 3
    capture $n-1-netvm-fwa 15 $A $B
    step qvm-prefs $VM netvm $B; sleep 5
    capture $n-2-after-netvm-fwb 15 $A $B
    echo "    curl http://<public-ip>/: $(curl_code $VM)"
    step qvm-prefs $VM netvm "''"; sleep 3
    capture $n-3-after-netvm-none 15 $A $B
    step qvm-prefs $VM netvm $A; sleep 5
    capture $n-4-after-netvm-fwa 15 $A $B
    echo "    curl http://<public-ip>/: $(curl_code $VM)"
    qvm-shutdown --wait --timeout 120 $VM
    qvm-prefs --default $VM netvm
  done
  ;;
default)
  ORIG=$(qubes-prefs default_netvm)
  QUBES="$APVH $BPV $ZPVH $HVMPV $HVM"; load_ips $QUBES
  qvm-shutdown --wait --timeout 120 $QUBES 2>/dev/null
  for q in $QUBES; do qvm-prefs --default $q netvm; done
  qvm-shutdown --wait --timeout 120 $A 2>/dev/null
  qvm-start --skip-if-running $B
  if [[ " $PARTS " == *" 1 "* ]]; then
    echo "#### part 1: change default_netvm while PVH, PV and PV-driver HVM qubes run on it (emulated-card HVM halted)"
    for q in $APVH $BPV $ZPVH $HVMPV; do start_retry $q && traffic $q; done
    sleep 5; netstate $APVH $BPV $ZPVH $HVMPV
    QUBES="$APVH $BPV $ZPVH $HVMPV"
    step qubes-prefs default_netvm $B; sleep 5
    capture p1-after-change 15 $ORIG $B
    step qubes-prefs default_netvm $ORIG; sleep 5
    capture p1-after-change-back 15 $ORIG $B
    qvm-shutdown --wait --timeout 120 $HVMPV
  fi
  if [[ " $PARTS " == *" 2 "* ]]; then
    echo "#### part 2: the same change, and a reset of default_netvm, while an HVM that uses its emulated network card also runs on it"
    for q in $APVH $BPV $ZPVH; do qvm-check -q --running $q || { start_retry $q && traffic $q; }; done
    QUBES="$APVH $BPV $ZPVH $HVM"
    start_hvm $HVM
    netstate $QUBES
    capture p2-1-before 20 $ORIG $B
    step qubes-prefs default_netvm $B
    echo "    default_netvm is now $(qubes-prefs default_netvm)"
    netstate $QUBES
    capture p2-2-after-attempt 20 $ORIG $B
    [ "$(qubes-prefs default_netvm)" = "$ORIG" ] || step qubes-prefs default_netvm $ORIG
    step qubes-prefs --default default_netvm
    echo "    default_netvm is now [$(qubes-prefs default_netvm)]"
    netstate $QUBES
    capture p2-3-after-reset-attempt 20 $ORIG $B
    [ "$(qubes-prefs default_netvm)" = "$ORIG" ] || step qubes-prefs default_netvm $ORIG
  fi
  if [[ " $PARTS " == *" 3 "* ]]; then
    echo "#### part 3: set the netvm the emulated-card HVM already uses, then reset it to the default"
    step qvm-prefs $HVM netvm "$(qubes-prefs default_netvm)"
    step qvm-prefs --default $HVM netvm
    netstate $HVM
  fi
  qvm-shutdown --wait --timeout 120 $APVH $BPV $ZPVH $HVMPV $HVM
  [ "$(qubes-prefs default_netvm)" = "$ORIG" ] || qubes-prefs default_netvm "$ORIG"
  echo "  $(hm) test qubes halted, default_netvm=$(qubes-prefs default_netvm)"
  ;;
esac
echo "== $WHAT-$TAG end $(ts)"
