#!/bin/bash
# IF10 / qubes-issues#6829 regression, PV-driver HVM: traffic loop started and checked before the change, captures after it
TAG=${1:?tag}
D=/root/completion-20261212/IF10
L=$D/regress-hvmpv-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
A=e2e-if10-fwa; B=e2e-if10-fwb; VM=e2e-if10-hvmpv
ts() { date -u +%H:%M:%S; }
cap() { local pids=() q; for q in $A $B; do timeout 240 qvm-run -p -u root $q "TZ=UTC timeout 15 tcpdump -n -l -i any 'udp port 9999' 2>&1" > $L/cap-$1-$q.txt 2>&1 & pids+=($!); done; wait "${pids[@]}"
  echo "    $(ts) UDP packets in the 15 s window ($1): $A=$(grep -c ' IP ' $L/cap-$1-$A.txt) $B=$(grep -c ' IP ' $L/cap-$1-$B.txt)"; }
echo "== regress-hvmpv-$TAG start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0
qvm-shutdown --wait --timeout 120 $VM 2>/dev/null; qvm-prefs $VM netvm $A
qvm-start $VM && echo "  $(ts) started, domid $(xl domid $VM), stubdomain domid $(xl domid $VM-dm)"
echo "  stubdomain device/vif: [$(xenstore-list /local/domain/$(xl domid $VM-dm)/device/vif 2>/dev/null | tr '\n' ' ')]; guest NICs: $(qvm-run -p -u root $VM 'for i in /sys/class/net/eth*; do echo -n "$(basename $i)=$(readlink $i/device/driver | sed s#.*/##) "; done' 2>/dev/null)"
qvm-run -p -u root $VM '(setsid bash -c "while :; do echo regress > /dev/udp/<public-ip>/9999 2>/dev/null; sleep 1; done" </dev/null >/dev/null 2>&1 &); sleep 1; pgrep -fc "dev/udp/<public-ip>" | sed "s/^/  UDP loop processes: /"' 2>&1
cap 1-netvm-fwa
echo "### $(ts) qvm-prefs $VM netvm $B"; qvm-prefs $VM netvm $B; echo "    exit code $?"
sleep 8
echo "    xl network-list $VM: $(xl network-list $VM | awk 'NR>1{printf "backend-domid=%s state=%s ", $2, $5}')"
cap 2-after-netvm-fwb
echo "### $(ts) qvm-prefs $VM netvm ''"; qvm-prefs $VM netvm ''; echo "    exit code $?"
sleep 3
cap 3-after-netvm-none
echo "### $(ts) qvm-prefs $VM netvm $A"; qvm-prefs $VM netvm $A; echo "    exit code $?"
sleep 8
cap 4-after-netvm-fwa
qvm-shutdown --wait --timeout 120 $VM
echo "== regress-hvmpv-$TAG end $(date -u +%FT%TZ)"
