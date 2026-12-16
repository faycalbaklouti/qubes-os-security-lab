#!/bin/bash
# Live runs for the proper fix behind QubesOS/qubes-core-admin#1029, in dom0 of a Qubes OS 4.3.2 host:
#   setup            create the throwaway qubes (two net qubes with an uplink qube, HVMs, PVH, PV)
#   repro <tag>      the issue's scenario: an HVM on its emulated NIC changes net qube while running
#   stale <tag>      part 1 (stock packages): leave the HVM on netvm none with its stubdomain vif behind;
#   stale2 <tag>     part 2 (patched packages): give that running HVM a net qube again
#   regress <tag>    PV, PVH and PV-driver HVM qubes change net qube while running
#   nonet <tag>      an HVM started without a net qube gets one, with the standard and the full image
#   cleanup          remove the throwaway qubes
WHAT=${1:?setup|repro|stale|stale2|regress|nonet|cleanup}; TAG=${2:-x}
. /root/test-run/RESUBMIT-V3-core-admin-1029/lib1029.sh
L=$D/logs/$WHAT-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
header "$WHAT-$TAG"
case $WHAT in
setup)
  qvm-check -q $NET 2>/dev/null || qvm-create --class AppVM --template $T --label red \
    --prop provides_network=True --prop netvm='' --prop memory=400 --prop maxmem=600 --prop vcpus=1 $NET
  for q in $A $B; do
    qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template $T --label red \
      --prop provides_network=True --prop netvm=$NET --prop memory=400 --prop maxmem=600 --prop vcpus=1 $q
  done
  qvm-check -q $HVM 2>/dev/null || qvm-create --class AppVM --template $T --label orange \
    --prop virt_mode=hvm --prop memory=1200 --prop maxmem=1200 --prop vcpus=2 $HVM
  case "$(qvm-prefs $HVM kernelopts)" in
    *module_blacklist=xen_netfront*) ;;
    *) qvm-prefs $HVM kernelopts "$(qvm-prefs $HVM kernelopts) xen_emul_unplug=ide-disks module_blacklist=xen_netfront" ;;
  esac
  qvm-check -q $HVMFULL 2>/dev/null || { qvm-clone -q $HVM $HVMFULL; qvm-features $HVMFULL stubdom-qrexec 1; }
  qvm-check -q $HVMPV 2>/dev/null || qvm-create --class AppVM --template $T --label yellow \
    --prop virt_mode=hvm --prop memory=1000 --prop maxmem=1000 --prop vcpus=1 $HVMPV
  qvm-check -q $APVH 2>/dev/null || qvm-create --class AppVM --template $T --label green --prop memory=400 --prop maxmem=600 --prop vcpus=1 $APVH
  qvm-check -q $BPV 2>/dev/null || qvm-create --class AppVM --template $T --label green --prop virt_mode=pv --prop memory=400 --prop maxmem=600 --prop vcpus=1 $BPV
  for q in $NET $A $B $HVM $HVMFULL $HVMPV $APVH $BPV; do qvm-prefs $q qrexec_timeout 600; done
  for q in $NET $A $B $HVM $HVMFULL $HVMPV $APVH $BPV; do
    echo "-- $q: $(qvm-prefs $q | grep -E '^(virt_mode|kernelopts|netvm|ip|memory|provides_network) ' | tr -s ' ' | tr '\n' ';') features: $(qvm-features $q | tr '\n' ' ')"
  done
  qvm-start --skip-if-running $NET $A $B
  for n in $NET $A $B; do
    wait_qrexec $n
    qvm-run -q -u root $n 'pgrep -f "http.server 8000" >/dev/null || (setsid python3 -m http.server 8000 --bind 0.0.0.0 --directory /tmp </dev/null >/dev/null 2>&1 &)'
    qvm-run -q -u root $n 'nft list chain ip qubes custom-input | grep -q "dport 8000" || nft add rule ip qubes custom-input tcp dport 8000 accept'
    echo "-- $n: http server on 8000: $(qvm-run -p -u root $n 'ss -ltn | grep -c :8000'); default route: $(qvm-run -p -u root $n 'ip -o route show default' | tr -s ' ')"
  done
  echo "default_netvm=$(qubes-prefs default_netvm)"; xl list | sed 's/^/    /'
  ;;
repro)
  QUBES=$HVM
  qvm-shutdown --wait --timeout 120 $HVM 2>/dev/null
  qvm-prefs $HVM netvm $A
  load_ips $HVM $A $B $NET
  qvm-start --skip-if-running $NET $A $B
  start_hvm $HVM
  netstate $HVM; routes $HVM
  echo "    curl http://${GW[$A]}:8000/ ($A gateway): $(curl_gw $HVM $A); http://${GW[$NET]}:8000/ (uplink qube, two hops): $(curl_gw $HVM $NET)"
  capture 1-netvm-fwa 20 $A $B
  step qvm-prefs $HVM netvm $B
  netstate $HVM; routes $HVM
  capture 2-after-netvm-fwb 20 $A $B
  guest_checks $HVM $B
  step qvm-prefs $HVM netvm "''"
  netstate $HVM; routes $HVM
  capture 3-after-netvm-none 20 $A $B
  step qvm-prefs $HVM netvm $A
  netstate $HVM; routes $HVM
  capture 4-after-netvm-fwa-again 20 $A $B
  guest_checks $HVM $A
  echo "#### $(hm) netvm change while the HVM is halted, then start"
  qvm-shutdown --wait --timeout 120 $HVM && echo "  $(hm) $HVM halted"
  step qvm-prefs $HVM netvm $B
  start_hvm $HVM
  netstate $HVM
  capture 5-restarted-on-fwb 20 $A $B
  echo "    stubdomain console tail:"; tail -n 12 /var/log/xen/console/guest-$HVM-dm.log | sed 's/^/      | /'
  qvm-shutdown --wait --timeout 120 $HVM
  qvm-prefs $HVM netvm $A
  ;;
stale)
  qvm-start --skip-if-running $NET $A $B
  echo "#### $HVM: change of net qube under the stock packages, kept running: guest vif on $B, stubdomain vif left on $A"
  QUBES=$HVM
  qvm-shutdown --wait --timeout 120 $HVM 2>/dev/null
  qvm-prefs $HVM netvm $A
  load_ips $HVM $A $B $NET
  start_hvm $HVM
  step qvm-prefs $HVM netvm $B
  netstate $HVM; routes $HVM
  capture 1-stock-hvm-on-fwb 20 $A $B
  echo "#### $HVMFULL: netvm none under the stock packages, kept running: no guest vif, stubdomain vif left on $A"
  QUBES=$HVMFULL
  qvm-shutdown --wait --timeout 120 $HVMFULL 2>/dev/null
  qvm-prefs $HVMFULL netvm $A
  load_ips $HVMFULL $A $B $NET
  start_hvm $HVMFULL
  step qvm-prefs $HVMFULL netvm "''"
  netstate $HVMFULL; routes $HVMFULL
  capture 2-stock-hvmfull-netvm-none 20 $A $B
  echo "  $(hm) both HVMs stay running on the old stubdomain image; the patched packages take over next"
  ;;
stale2)
  echo "#### $HVM (running since the stock packages, stubdomain vif on $A, guest vif on $B): change to none, then to $A"
  QUBES=$HVM; load_ips $HVM $A $B $NET
  netstate $HVM; routes $HVM
  step qvm-prefs $HVM netvm "''"
  netstate $HVM; routes $HVM
  capture 1-patched-hvm-netvm-none 20 $A $B
  step qvm-prefs $HVM netvm $A
  netstate $HVM; routes $HVM
  capture 2-patched-hvm-on-fwa 20 $A $B
  echo "    (the stubdomain still runs the old image, so it cannot bridge the new vif; expected: cut off until the qube restarts)"
  echo "#### $HVMFULL (running since the stock packages, no guest vif, stubdomain vif left on $A): change to $B"
  QUBES=$HVMFULL; load_ips $HVMFULL $A $B $NET
  netstate $HVMFULL; routes $HVMFULL
  step qvm-prefs $HVMFULL netvm $B
  netstate $HVMFULL; routes $HVMFULL
  capture 3-patched-hvmfull-on-fwb 20 $A $B
  echo "    libxl log lines about the replacement:"; grep -h "replacing it" /var/log/libvirt/libxl/libxl-driver.log 2>/dev/null | tail -3 | sed 's/^/      | /'
  qvm-shutdown --wait --timeout 120 $HVM $HVMFULL
  qvm-prefs $HVM netvm $A; qvm-prefs $HVMFULL netvm $A
  ;;
regress)
  qvm-start --skip-if-running $NET $A $B
  for VM in $BPV $APVH $HVMPV; do
    QUBES=$VM; n=${VM#$P-}
    echo "#### $VM ($(qvm-prefs $VM virt_mode))"
    qvm-shutdown --wait --timeout 120 $VM 2>/dev/null
    qvm-prefs $VM netvm $A
    load_ips $VM $A $B $NET
    start_retry $VM && echo "  $(hm) started, domid $(xl domid $VM)"
    wait_qrexec $VM
    if [ "$(qvm-prefs $VM virt_mode)" = hvm ]; then
      sleep 5; echo "  stubdomain device/vif: [$(dmvif $VM)] (empty: the guest's PV driver unplugged the emulated NIC)"
    fi
    traffic $VM; sleep 3
    netstate $VM; routes $VM
    capture $n-1-netvm-fwa 15 $A $B
    step qvm-prefs $VM netvm $B; sleep 3
    netstate $VM; routes $VM
    capture $n-2-after-netvm-fwb 15 $A $B
    echo "    curl http://${GW[$B]}:8000/ ($B gateway): $(curl_gw $VM $B)"
    step qvm-prefs $VM netvm "''"; sleep 3
    netstate $VM
    capture $n-3-after-netvm-none 15 $A $B
    step qvm-prefs $VM netvm $A; sleep 3
    netstate $VM; routes $VM
    capture $n-4-after-netvm-fwa 15 $A $B
    echo "    curl http://${GW[$A]}:8000/ ($A gateway): $(curl_gw $VM $A)"
    qvm-shutdown --wait --timeout 120 $VM
    qvm-prefs --default $VM netvm
  done
  ;;
nonet)
  qvm-start --skip-if-running $NET $A $B
  for VM in $HVM $HVMFULL; do
    QUBES=$VM; load_ips $A $B $NET
    echo "#### $VM (stubdom image: $(qvm-features $VM stubdom-qrexec >/dev/null 2>&1 && echo full || echo standard)) started without a net qube"
    qvm-shutdown --wait --timeout 120 $VM 2>/dev/null
    qvm-prefs $VM netvm ''
    echo "    netvm before start: [$(qvm-prefs $VM netvm)]"
    start_retry $VM && echo "  $(hm) $VM started: domid $(xl domid $VM), stubdomain domid $(xl domid $VM-dm)"
    wait_qrexec $VM
    echo "    guest NICs: $(qvm-run -p -u root $VM 'ls /sys/class/net | tr "\n" " "' 2>/dev/null)"
    netstate $VM
    step qvm-prefs $VM netvm $A; sleep 5
    load_ips $VM
    netstate $VM; routes $VM
    echo "    stubdomain console tail:"; tail -n 6 /var/log/xen/console/guest-$VM-dm.log | sed 's/^/      | /'
    step qvm-prefs $VM netvm "''"
    netstate $VM
    qvm-shutdown --wait --timeout 120 $VM
    qvm-prefs $VM netvm $A
  done
  echo "#### $HVMFULL (full image) on its emulated NIC: the issue's change"
  QUBES=$HVMFULL; load_ips $HVMFULL $A $B $NET
  start_hvm $HVMFULL
  netstate $HVMFULL; routes $HVMFULL
  capture full-1-netvm-fwa 20 $A $B
  step qvm-prefs $HVMFULL netvm $B
  netstate $HVMFULL; routes $HVMFULL
  capture full-2-after-netvm-fwb 20 $A $B
  guest_checks $HVMFULL $B
  echo "    stubdomain console tail:"; tail -n 8 /var/log/xen/console/guest-$HVMFULL-dm.log | sed 's/^/      | /'
  qvm-shutdown --wait --timeout 120 $HVMFULL
  qvm-prefs $HVMFULL netvm $A
  ;;
cleanup)
  for vm in $HVM $HVMFULL $HVMPV $APVH $BPV $A $B $NET; do qvm-kill $vm >/dev/null 2>&1; done; sleep 5
  for vm in $HVM $HVMFULL $HVMPV $APVH $BPV $A $B $NET; do qvm-remove -f $vm >/dev/null 2>&1; done
  echo "  qubes left: $(qvm-ls --raw-list | grep -c "^$P-")"
  ;;
esac
echo "== $WHAT-$TAG end $(ts)"
