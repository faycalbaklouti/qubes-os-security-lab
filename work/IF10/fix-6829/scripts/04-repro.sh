#!/bin/bash
# IF10 / qubes-issues#6829: change netvm of a running HVM that uses its emulated NIC, capture where its traffic goes
TAG=${1:?tag}
L=/root/completion-20261212/IF10/run-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
HVM=e2e-if10-hvm; A=e2e-if10-fwa; B=e2e-if10-fwb
ts() { date -u +%H:%M:%S; }
echo "== run-$TAG start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0 xen-runtime xen-hvm-stubdom-linux libvirt-daemon-driver-libxl
xl info | grep xen_version
state() {
  echo "--- state at $(ts): qvm-prefs netvm=[$(qvm-prefs $HVM netvm)]"
  echo "    guest vif (xl network-list $HVM): $(xl network-list $HVM | awk 'NR>1{printf "backend-domid=%s state=%s ", $2, $5}')"
  echo "    stubdom vif (xl network-list $HVM-dm): $(xl network-list $HVM-dm | awk 'NR>1{printf "backend-domid=%s state=%s ", $2, $5}')"
  for q in $A $B; do
    echo "    $q (domid $(xl domid $q)): /connected-ips=[$(qvm-run -p -u root $q 'qubesdb-read /connected-ips' 2>/dev/null)] antispoof-allowed=[$(qvm-run -p -u root $q 'nft list set ip qubes allowed' 2>/dev/null | tr -d '\n\t' | sed -n 's/.*elements = {\(.*\)}.*}.*/\1/p')] hvm-forward-rule=$(qvm-run -p -u root $q 'nft list chain ip qubes-firewall qubes-forward 2>/dev/null | grep -c "saddr 10.137.0.25"' 2>/dev/null)"
  done
}
[ "$(qvm-prefs $HVM netvm)" = "$A" ] || { echo "netvm is not $A, aborting"; exit 1; }
echo "domids: $HVM=$(xl domid $HVM) $HVM-dm=$(xl domid $HVM-dm) $A=$(xl domid $A) $B=$(xl domid $B) sys-net=$(xl domid sys-net)"
cat > /tmp/if10-traffic.sh <<'EOF'
#!/bin/bash
i=0
while :; do
  i=$((i+1))
  printf 'IF10-6829 seq=%d t=%s\n' "$i" "$(date -u +%T)" > /dev/udp/<public-ip>/9999
  if (( i % 2 == 0 )); then
    code=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://<public-ip>/)
    echo "$(date -u +%T) seq=$i http=$code"
  fi
  sleep 1
done
EOF
qvm-run -p -u root $HVM 'cat > /root/traffic.sh && chmod +x /root/traffic.sh && (setsid /root/traffic.sh > /root/traffic.log 2>&1 < /dev/null &); echo traffic started' < /tmp/if10-traffic.sh
for q in $A $B sys-net; do
  echo "capture $q launched at dom0 $(date -u +%T.%N)"
  qvm-run -p -u root $q "echo clock-in-$q \$(date -u +%T.%N); TZ=UTC timeout 75 tcpdump -n -l -i any 'udp port 9999 or (tcp port 80 and host <public-ip>)' 2>&1" > $L/cap-$q.txt 2>&1 &
done
sleep 3
state
sleep 12
echo "### $(ts) CHANGE 1: qvm-prefs $HVM netvm $B"
qvm-prefs $HVM netvm $B; echo "rc=$?"
state
sleep 20
echo "### $(ts) CHANGE 2: qvm-prefs $HVM netvm '' (disconnect)"
qvm-prefs $HVM netvm ''; echo "rc=$?"
state
sleep 25
wait
qvm-run -p -u root $HVM 'pkill -f /root/traffic.sh; cat /root/traffic.log' > $L/guest-traffic.log 2>&1
echo "== run-$TAG end $(date -u +%FT%TZ)"
