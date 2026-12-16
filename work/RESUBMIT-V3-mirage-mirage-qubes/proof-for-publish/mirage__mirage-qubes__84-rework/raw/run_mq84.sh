#!/bin/bash
set -eu
D=/root/e2e/RV3MQ84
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
  for vm in e2e-rv3mq-mq e2e-rv3mq-peer e2e-rv3mq-mcli e2e-rv3mq-mfw e2e-rv3mq-mnet; do
    qvm-kill "$vm" 2>/dev/null || true
    qretry qvm-remove -f "$vm" 2>/dev/null || true
  done
}
trap cleanup EXIT

{
  echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname) ksm_run: $(cat /sys/kernel/mm/ksm/run)"
  echo "date_utc: $(date -u +%FT%TZ)"
  echo "pr: mirage/mirage-qubes#84 (RESUBMIT-V3 rework)"
  echo "base_sha: 9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15"
  echo "new_sha: 60a50fece3b333ba7bdae9d23c08b71e2522874d"
  echo "dom0_uname: $(uname -r)"
  xl info | grep -E "xen_version"
  rpm -q qubes-core-dom0 xen-hypervisor qubes-core-qrexec-dom0 qubes-db-dom0
} | tee "$D/out/versions.txt"

for vm in e2e-rv3mq-mq e2e-rv3mq-peer e2e-rv3mq-mcli e2e-rv3mq-mfw e2e-rv3mq-mnet; do
  qvm-kill "$vm" 2>/dev/null || true
  qretry qvm-remove -f "$vm" 2>/dev/null || true
done

qretry qvm-create --class AppVM --template fedora-44-xfce --label yellow \
  --property netvm="" --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-rv3mq-peer

qretry qvm-create --class StandaloneVM --label green \
  --property virt_mode=pvh \
  --property memory=48 --property maxmem=48 --property vcpus=1 \
  --property netvm="" --property audiovm="" --property guivm="" \
  e2e-rv3mq-mq
qretry qvm-features e2e-rv3mq-mq no-default-kernelopts 1
qretry qvm-features e2e-rv3mq-mq skip-update 1

qretry qvm-start e2e-rv3mq-peer
sleep 2
PEER_DOMID=$(xl domid e2e-rv3mq-peer)
echo "peer_domid=$PEER_DOMID" | tee -a "$D/out/versions.txt"
vmexec e2e-rv3mq-peer "rpm -q qubes-libvchan-xen xen-runtime python3" < /dev/null | tee -a "$D/out/versions.txt"
vmexec e2e-rv3mq-peer "cat > /root/mq84_peer.py && chmod +x /root/mq84_peer.py" < "$D/mq84_peer.py"

run_peer_case() {
  local pass=$1
  local proto=$2
  local sub=$3
  local kname="e2e-rv3mq-mq-$pass"
  local odir="$D/out/$pass"
  mkdir -p "$odir"
  local logf="$odir/${proto}_${sub}.txt"

  echo "=== [$pass] $proto $sub $(date -u +%FT%TZ) ===" > "$logf"
  qvm-kill e2e-rv3mq-mq 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-rv3mq-mq kernel "$kname"
  qretry qvm-prefs e2e-rv3mq-mq -- kernelopts "--peer-domid=$PEER_DOMID --mode=$proto -l *:info"

  CON=/var/log/xen/console/guest-e2e-rv3mq-mq.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)

  qretry qvm-start e2e-rv3mq-mq
  UDOM=$(xl domid e2e-rv3mq-mq)
  echo "unikernel_domid=$UDOM sha256=$(sha256sum /var/lib/qubes/vm-kernels/$kname/vmlinuz | awk '{print $1}')" >> "$logf"
  if [ "$proto" != "db" ]; then sleep 1; fi
  timeout 14 /usr/lib/qubes/qrexec-client -d e2e-rv3mq-peer "root:python3 /root/mq84_peer.py $proto $UDOM $sub" < /dev/null >> "$logf" 2>&1 || echo "peer_exit=$?" >> "$logf"
  sleep 1
  echo "unikernel_alive=$(xl list e2e-rv3mq-mq >/dev/null 2>&1 && echo YES || echo NO_CRASHED)" >> "$logf"
  echo "--- console ---" >> "$logf"
  tail -n +$((N0+1)) "$CON" >> "$logf" 2>&1 || true
  cat "$logf" >> "$odir/all-cases.txt"
  echo "[done $pass $proto $sub]"
}

for pass in base new; do
  rm -f "$D/out/$pass/all-cases.txt"
  run_peer_case "$pass" db nonul64
  run_peer_case "$pass" db neg
  run_peer_case "$pass" db oversize
  run_peer_case "$pass" gui clipboard
  run_peer_case "$pass" gui neg
  run_peer_case "$pass" gui oversize
  run_peer_case "$pass" rexec readlines
  run_peer_case "$pass" rexec longline
  run_peer_case "$pass" rexec negframe
  run_peer_case "$pass" rexec hugeframe
done

qvm-kill e2e-rv3mq-mq e2e-rv3mq-peer 2>/dev/null || true

# Part 2: Full qubes-mirage-firewall regression built against mirage-qubes base vs head!
qretry qvm-create --class AppVM --template fedora-44-xfce --label red \
  --property netvm="" --property provides_network=True \
  --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-rv3mq-mnet
qretry qvm-create --class StandaloneVM --label green \
  --property virt_mode=pvh \
  --property memory=64 --property maxmem=64 --property vcpus=1 \
  --property netvm=e2e-rv3mq-mnet --property provides_network=True \
  --property audiovm="" --property guivm="" \
  e2e-rv3mq-mfw
qretry qvm-features e2e-rv3mq-mfw qubes-firewall 1
qretry qvm-features e2e-rv3mq-mfw no-default-kernelopts 1
qretry qvm-features e2e-rv3mq-mfw skip-update 1
qretry qvm-prefs e2e-rv3mq-mfw kernelopts ""

qretry qvm-create --class AppVM --template fedora-44-xfce --label yellow \
  --property netvm=e2e-rv3mq-mfw --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-rv3mq-mcli

qretry qvm-start e2e-rv3mq-mnet
sleep 2
vmexec e2e-rv3mq-mnet "cat > /root/net_responder.py" < "$D/net_responder.py"
vmexec e2e-rv3mq-mnet "(setsid python3 /root/net_responder.py > /root/resp.log 2>&1 < /dev/null &)" < /dev/null
sleep 2

for pass in base new; do
  kname="e2e-rv3mq-mqfw-$pass"
  odir="$D/out/fw-regression-$pass"
  mkdir -p "$odir"
  echo "=== Firewall Regression [$pass] ($kname) $(date -u +%FT%TZ) ===" | tee "$odir/run.txt"
  qvm-kill e2e-rv3mq-mcli e2e-rv3mq-mfw 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-rv3mq-mfw kernel "$kname"
  CON=/var/log/xen/console/guest-e2e-rv3mq-mfw.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)
  qretry qvm-start e2e-rv3mq-mfw
  sha256sum "/var/lib/qubes/vm-kernels/$kname/vmlinuz" | tee -a "$odir/run.txt"
  qretry qvm-start e2e-rv3mq-mcli
  sleep 2
  vmexec e2e-rv3mq-mcli "cat > /root/good_client_probe.py" < "$D/good_client_probe.py"
  vmexec e2e-rv3mq-mcli "python3 /root/good_client_probe.py fw_regression_$pass" < /dev/null | tee -a "$odir/run.txt"
  printf "2026-12-12 10:45:00\n" | /usr/lib/qubes/qrexec-client -d e2e-rv3mq-mfw "root:QUBESRPC qubes.SetDateTime dom0" >> "$odir/run.txt" 2>&1 || true
  echo "SetDateTime_rc=$?" | tee -a "$odir/run.txt"
  tail -n +$((N0+1)) "$CON" > "$odir/fw-console.txt"
  grep -E "SetDateTime|TODO: set time|QubesDB and qrexec|New firewall rules" "$odir/fw-console.txt" | tee -a "$odir/run.txt" || true
done
