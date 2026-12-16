#!/bin/bash
set -eu
D=/root/e2e/RV3MQ84
cd $D
mkdir -p "$D/out"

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
trap "cleanup; rm -rf /var/lib/qubes/vm-kernels/e2e-rv3mq-mq-base /var/lib/qubes/vm-kernels/e2e-rv3mq-mq-new" EXIT

{
  echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname) ksm_run: $(cat /sys/kernel/mm/ksm/run)"
  echo "date_utc: $(date -u +%FT%TZ)"
  echo "pr: mirage/mirage-qubes#84 (RESUBMIT-V3 rework)"
  echo "base_sha: 9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15"
  echo "new_sha: 60a50fece3b333ba7bdae9d23c08b71e2522874d"
  echo "dom0_uname: $(uname -r)"
  xl info | grep -E "xen_version"
  rpm -q qubes-core-dom0 xen-hypervisor qubes-core-qrexec-dom0 qubes-db-dom0
} | tee "$D/out/versions-rexec.txt"

for vm in e2e-rv3mq-mq e2e-rv3mq-peer e2e-rv3mq-mcli e2e-rv3mq-mfw e2e-rv3mq-mnet; do
  qvm-kill "$vm" 2>/dev/null || true
  qvm-remove -f "$vm" 2>/dev/null || true
done
. ./common.sh
install_kernel e2e-rv3mq-mq-base mq84-peer-base.xen; install_kernel e2e-rv3mq-mq-new mq-peer-new.xen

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
echo "peer_domid=$PEER_DOMID" | tee -a "$D/out/versions-rexec.txt"
vmexec e2e-rv3mq-peer "rpm -q qubes-libvchan-xen xen-runtime python3" < /dev/null | tee -a "$D/out/versions-rexec.txt"
vmexec e2e-rv3mq-peer "cat > /root/mq84_rexec_peer.py && chmod +x /root/mq84_rexec_peer.py" < "$D/mq84_rexec_peer.py"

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
  timeout 14 /usr/lib/qubes/qrexec-client -d e2e-rv3mq-peer "root:python3 /root/mq84_rexec_peer.py $proto $UDOM $sub" < /dev/null >> "$logf" 2>&1 || echo "peer_exit=$?" >> "$logf"
  sleep 1
  echo "unikernel_alive=$(xl list e2e-rv3mq-mq >/dev/null 2>&1 && echo YES || echo NO_CRASHED)" >> "$logf"
  echo "--- console ---" >> "$logf"
  tail -n +$((N0+1)) "$CON" >> "$logf" 2>&1 || true
  echo "[done $pass $proto $sub]"
}

for pass in base new; do
  rm -f "$D/out/$pass/all-rexec-cases.txt"
  for sub in readlines longline negframe hugeframe; do
    run_peer_case "$pass" rexec $sub
    cat "$D/out/$pass/rexec_$sub.txt" >> "$D/out/$pass/all-rexec-cases.txt"
  done
done

qvm-kill e2e-rv3mq-mq e2e-rv3mq-peer 2>/dev/null || true

echo REXEC-RERUN-DONE
