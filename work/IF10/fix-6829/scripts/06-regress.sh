#!/bin/bash
# IF10 / qubes-issues#6829 regression: qubes that use PV network drivers must still change netvm while running
TAG=${1:?tag}
D=/root/completion-20261212/IF10
L=$D/regress-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
A=e2e-if10-fwa; B=e2e-if10-fwb
ts() { date -u +%H:%M:%S; }
echo "== regress-$TAG start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0
qvm-check -q e2e-if10-pvh 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label green --prop memory=400 --prop maxmem=600 --prop vcpus=1 --prop netvm=$A --prop qrexec_timeout=600 e2e-if10-pvh
curl_code() { qvm-run -p -u root $1 'curl -s -m 5 -o /dev/null -w "%{http_code}" http://<public-ip>/' 2>/dev/null; }
for VM in e2e-if10-hvmpv e2e-if10-pvh; do
  echo "#### $VM ($(qvm-prefs $VM virt_mode))"
  qvm-shutdown --wait --timeout 120 $VM 2>/dev/null; qvm-prefs $VM netvm $A
  qvm-start $VM && echo "  $(ts) started, domid $(xl domid $VM)"
  if [ "$(qvm-prefs $VM virt_mode)" = hvm ]; then
    SX=$(xl domid $VM-dm)
    echo "  stubdomain $VM-dm domid $SX, its device/vif: [$(xenstore-list /local/domain/$SX/device/vif 2>/dev/null | tr '\n' ' ')] (empty = emulated NIC unplugged by the guest's PV driver)"
    echo "  guest uses: $(qvm-run -p -u root $VM 'for i in /sys/class/net/eth*; do echo -n "$(basename $i)=$(readlink $i/device/driver | sed s#.*/##) "; done' 2>/dev/null)"
  fi
  echo "  $(ts) netvm=$A curl http://<public-ip>/ -> $(curl_code $VM)"
  echo "  $(ts) qvm-prefs $VM netvm $B"; qvm-prefs $VM netvm $B; echo "    exit code $?"
  echo "    xl network-list: $(xl network-list $VM | awk 'NR>1{printf "backend-domid=%s state=%s ", $2, $5}')"
  qvm-run -p -u root $VM '(setsid bash -c "while :; do echo IF10-regress > /dev/udp/<public-ip>/9999; sleep 1; done" </dev/null >/dev/null 2>&1 &)' 2>/dev/null
  pids=(); for q in $A $B; do timeout 240 qvm-run -p -u root $q "TZ=UTC timeout 15 tcpdump -n -l -i any 'udp port 9999' 2>&1" > $L/cap-$VM-$q.txt 2>&1 & pids+=($!); done; wait "${pids[@]}"
  echo "    UDP packets in 15 s after the change: $A=$(grep -c ' IP ' $L/cap-$VM-$A.txt) $B=$(grep -c ' IP ' $L/cap-$VM-$B.txt)"
  echo "  $(ts) netvm=$B curl -> $(curl_code $VM)"
  echo "  $(ts) qvm-prefs $VM netvm ''"; qvm-prefs $VM netvm ''; echo "    exit code $?"
  echo "  $(ts) netvm=none curl -> $(curl_code $VM)"
  echo "  $(ts) qvm-prefs $VM netvm $A"; qvm-prefs $VM netvm $A; echo "    exit code $?"
  sleep 3
  echo "  $(ts) netvm=$A curl -> $(curl_code $VM)"
  qvm-shutdown --wait --timeout 120 $VM
done
echo "== regress-$TAG end $(date -u +%FT%TZ)"
