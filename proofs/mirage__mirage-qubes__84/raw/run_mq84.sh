#!/bin/bash
set -eu
D=/root/e2e/L6/mq84
rm -rf "$D/out" && mkdir -p "$D/out"

qretry() {
  local n=0
  until [ -S /var/run/qubesd.sock ] && "$@"; do
    n=$((n+1))
    if [ $n -ge 30 ]; then return 1; fi
    sleep 3
  done
}

# Immune to qubesd restarts: talks directly to qrexec-daemon!
vmexec() {
  local vm=$1; shift
  /usr/lib/qubes/qrexec-client -d "$vm" "root:$*"
}

cleanup() {
  for vm in e2e-l6-mq e2e-l6-peer e2e-l6-mcli e2e-l6-mfw e2e-l6-mnet; do
    qvm-kill "$vm" 2>/dev/null || true
    qretry qvm-remove -f "$vm" 2>/dev/null || true
  done
         /var/lib/qubes/vm-kernels/e2e-l6-mqfw-base /var/lib/qubes/vm-kernels/e2e-l6-mqfw-head
}
trap cleanup EXIT

{
  echo "date_utc: $(date -u +%FT%TZ)"
  echo "pr: mirage/mirage-qubes#84"
  echo "base_sha: 9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15"
  echo "head_sha: 96213ff1b063ff7fd4ea479f401a58d60a31294c"
  echo "dom0_uname: $(uname -r)"
  xl info | grep -E "xen_version"
  rpm -q qubes-core-dom0 xen-hypervisor qubes-core-qrexec-dom0 qubes-db-dom0
} | tee "$D/out/versions.txt"

for vm in e2e-l6-mq e2e-l6-peer e2e-l6-mcli e2e-l6-mfw e2e-l6-mnet; do
  qvm-kill "$vm" 2>/dev/null || true
  qretry qvm-remove -f "$vm" 2>/dev/null || true
done

qretry qvm-create --class AppVM --template fedora-44-xfce --label yellow \
  --property netvm="" --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-l6-peer

qretry qvm-create --class StandaloneVM --label green \
  --property virt_mode=pvh \
  --property memory=48 --property maxmem=48 --property vcpus=1 \
  --property netvm="" --property audiovm="" --property guivm="" \
  e2e-l6-mq
qretry qvm-features e2e-l6-mq no-default-kernelopts 1
qretry qvm-features e2e-l6-mq skip-update 1

qretry qvm-start e2e-l6-peer
sleep 2
PEER_DOMID=$(xl domid e2e-l6-peer)
echo "peer_domid=$PEER_DOMID" | tee -a "$D/out/versions.txt"
vmexec e2e-l6-peer "rpm -q qubes-libvchan-xen xen-runtime python3" < /dev/null | tee -a "$D/out/versions.txt"
vmexec e2e-l6-peer "cat > /root/mq84_peer.py && chmod +x /root/mq84_peer.py" < "$D/mq84_peer.py"

run_peer_case() {
  local pass=$1
  local proto=$2
  local sub=$3
  local kname="e2e-l6-mq-$pass"
  local odir="$D/out/$pass"
  mkdir -p "$odir"
  local logf="$odir/${proto}_${sub}.txt"

  echo "=== [$pass] $proto $sub $(date -u +%FT%TZ) ===" > "$logf"
  qvm-kill e2e-l6-mq 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-l6-mq kernel "$kname"
  qretry qvm-prefs e2e-l6-mq -- kernelopts "--peer-domid=$PEER_DOMID --mode=$proto -l *:info"

  CON=/var/log/xen/console/guest-e2e-l6-mq.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)

  qretry qvm-start e2e-l6-mq
  UDOM=$(xl domid e2e-l6-mq)
  echo "unikernel_domid=$UDOM sha256=$(sha256sum /var/lib/qubes/vm-kernels/$kname/vmlinuz | awk '{print $1}')" >> "$logf"
  if [ "$proto" != "db" ]; then sleep 1; fi
  timeout 14 /usr/lib/qubes/qrexec-client -d e2e-l6-peer "root:python3 /root/mq84_peer.py $proto $UDOM $sub" < /dev/null >> "$logf" 2>&1 || echo "peer_exit=$?" >> "$logf"
  sleep 1
  echo "unikernel_alive=$(xl list e2e-l6-mq >/dev/null 2>&1 && echo YES || echo NO_CRASHED)" >> "$logf"
  echo "--- console ---" >> "$logf"
  tail -n +$((N0+1)) "$CON" >> "$logf" 2>&1 || true
  cat "$logf" >> "$odir/all-cases.txt"
  echo "[done $pass $proto $sub]"
}

for pass in base head; do
  rm -f "$D/out/$pass/all-cases.txt"
  run_peer_case "$pass" db nonul64
  run_peer_case "$pass" db neg
  run_peer_case "$pass" db oversize
  run_peer_case "$pass" gui clipboard
  run_peer_case "$pass" gui neg
  run_peer_case "$pass" gui oversize
  run_peer_case "$pass" rexec readlines
  run_peer_case "$pass" rexec longline
  run_peer_case "$pass" rexec badport
  run_peer_case "$pass" rexec exit0
  run_peer_case "$pass" rexec negframe
  run_peer_case "$pass" rexec hugeframe
done

qvm-kill e2e-l6-mq e2e-l6-peer 2>/dev/null || true

# Part 2: Full qubes-mirage-firewall regression built against mirage-qubes base vs head!
qretry qvm-create --class AppVM --template fedora-44-xfce --label red \
  --property netvm="" --property provides_network=True \
  --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-l6-mnet
qretry qvm-create --class StandaloneVM --label green \
  --property virt_mode=pvh \
  --property memory=64 --property maxmem=64 --property vcpus=1 \
  --property netvm=e2e-l6-mnet --property provides_network=True \
  --property audiovm="" --property guivm="" \
  e2e-l6-mfw
qretry qvm-features e2e-l6-mfw qubes-firewall 1
qretry qvm-features e2e-l6-mfw no-default-kernelopts 1
qretry qvm-features e2e-l6-mfw skip-update 1
qretry qvm-prefs e2e-l6-mfw kernelopts ""

qretry qvm-create --class AppVM --template fedora-44-xfce --label yellow \
  --property netvm=e2e-l6-mfw --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-l6-mcli

qretry qvm-start e2e-l6-mnet
sleep 2
vmexec e2e-l6-mnet "cat > /root/net_responder.py" < "$D/net_responder.py"
vmexec e2e-l6-mnet "(setsid python3 /root/net_responder.py > /root/resp.log 2>&1 < /dev/null &)" < /dev/null
sleep 2

for pass in base head; do
  kname="e2e-l6-mqfw-$pass"
  odir="$D/out/fw-regression-$pass"
  mkdir -p "$odir"
  echo "=== Firewall Regression [$pass] ($kname) $(date -u +%FT%TZ) ===" | tee "$odir/run.txt"
  qvm-kill e2e-l6-mcli e2e-l6-mfw 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-l6-mfw kernel "$kname"
  CON=/var/log/xen/console/guest-e2e-l6-mfw.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)
  qretry qvm-start e2e-l6-mfw
  sha256sum "/var/lib/qubes/vm-kernels/$kname/vmlinuz" | tee -a "$odir/run.txt"
  qretry qvm-start e2e-l6-mcli
  sleep 2
  vmexec e2e-l6-mcli "cat > /root/good_client_probe.py" < "$D/good_client_probe.py"
  vmexec e2e-l6-mcli "python3 /root/good_client_probe.py fw_regression_$pass" < /dev/null | tee -a "$odir/run.txt"
  printf "2026-12-12 10:45:00\n" | /usr/lib/qubes/qrexec-client -d e2e-l6-mfw "root:QUBESRPC qubes.SetDateTime dom0" >> "$odir/run.txt" 2>&1 || true
  echo "SetDateTime_rc=$?" | tee -a "$odir/run.txt"
  tail -n +$((N0+1)) "$CON" > "$odir/fw-console.txt"
  grep -E "SetDateTime|TODO: set time|QubesDB and qrexec|New firewall rules" "$odir/fw-console.txt" | tee -a "$odir/run.txt" || true
done
