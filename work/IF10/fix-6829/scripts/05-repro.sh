#!/bin/bash
# IF10 / qubes-issues#6829 v2: change netvm of a running HVM that uses its emulated NIC.
# Every capture window starts after the change has completed, so each captured packet was sent after the change.
TAG=${1:?tag}
D=/root/completion-20261212/IF10
L=$D/run-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
HVM=e2e-if10-hvm; A=e2e-if10-fwa; B=e2e-if10-fwb
FILTER="udp port 9999 or (tcp port 80 and host <public-ip>)"
ts() { date -u +%H:%M:%S; }
echo "== run-$TAG start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0 xen-runtime xen-hvm-stubdom-linux libvirt-daemon-driver-libxl; xl info | grep xen_version
xlstate() {
  echo "  $(ts) qvm-prefs $HVM netvm = [$(qvm-prefs $HVM netvm)]"
  echo "    guest vif   (xl network-list $HVM):    $(xl network-list $HVM | awk 'NR>1{printf "backend-domid=%s state=%s ", $2, $5}')"
  echo "    stubdom vif (xl network-list $HVM-dm): $(xl network-list $HVM-dm | awk 'NR>1{printf "backend-domid=%s state=%s ", $2, $5}')"
}
capture() {
  echo "## $(ts) capture window $1: 20 s of tcpdump in $A, $B and sys-net, started after the step above"
  local pids=() q
  for q in $A $B sys-net; do
    timeout 240 qvm-run -p -u root $q "echo capture-start-in-$q \$(date -u +%T); TZ=UTC timeout 20 tcpdump -n -l -i any '$FILTER' 2>&1" > $L/cap-$1-$q.txt 2>&1 &
    pids+=($!)
  done
  wait "${pids[@]}"
  for q in $A $B sys-net; do
    printf '   %-13s %3s packets, %3s from/to the HVM address 10.137.0.25   first: %s\n' "$q" "$(grep -c ' IP ' $L/cap-$1-$q.txt)" "$(grep -c '10\.137\.0\.25' $L/cap-$1-$q.txt)" "$(grep ' IP ' $L/cap-$1-$q.txt | head -1)"
  done
}
start_hvm() {
  qvm-start $HVM && echo "  $(ts) $HVM started: domid $(xl domid $HVM), stubdomain $HVM-dm domid $(xl domid $HVM-dm)"
  qvm-run -p -u root $HVM 'bash -s' < $D/guest-setup.sh 2>&1 | sed 's/^/    guest: /'
  sleep 30
  local s=$(date +%s); qvm-run -p -u root $A true; echo "  $(ts) settle check: qvm-run to $A took $(( $(date +%s) - s )) s"
}
echo "domids: $A=$(xl domid $A) $B=$(xl domid $B) sys-net=$(xl domid sys-net)"
qvm-shutdown --wait --timeout 120 $HVM 2>/dev/null
qvm-prefs $HVM netvm $A
start_hvm
xlstate
capture A-netvm-fwa
echo "### $(ts) STEP 1: qvm-prefs $HVM netvm $B"
qvm-prefs $HVM netvm $B; echo "    exit code $?"
xlstate
capture B-after-netvm-fwb
echo "### $(ts) STEP 2: qvm-prefs $HVM netvm '' (disconnect)"
qvm-prefs $HVM netvm ''; echo "    exit code $?"
xlstate
capture C-after-netvm-none
echo "## $(ts) guest: last curl results and routes"
qvm-run -p -u root $HVM 'tail -8 /root/traffic.log; ip -br addr; ip route' 2>&1 | sed 's/^/    guest: /'
echo "## $(ts) net qube state for 10.137.0.25"
for q in $A $B; do
  echo "-- $q (domid $(xl domid $q))"
  qvm-run -p -u root $q 'echo "  /connected-ips=[$(qubesdb-read /connected-ips)]"; echo "  antispoof allowed: $(nft list set ip qubes allowed | tr -d "\n\t" | sed -n "s/.*elements = {\(.*\)}.*}.*/\1/p")"; echo "  qubes-forward: $(nft list chain ip qubes-firewall qubes-forward | grep -o "ip saddr 10.137.0.25 jump [^ ]*")"; echo "  route: $(ip route | grep 10.137.0.25)"' 2>&1
done
echo "### $(ts) STEP 3: shut down, set netvm $B, start again"
qvm-shutdown --wait --timeout 120 $HVM; qvm-prefs $HVM netvm $B; echo "    exit code $?"
start_hvm
xlstate
capture D-restarted-on-fwb
qvm-run -p -u root $HVM 'pkill -f /root/traffic.sh; tail -3 /root/traffic.log' 2>&1 | sed 's/^/    guest: /'
qvm-shutdown --wait --timeout 120 $HVM; qvm-prefs $HVM netvm $A
echo "== run-$TAG end $(date -u +%FT%TZ)"
