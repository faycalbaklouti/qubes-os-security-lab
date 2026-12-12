#!/bin/bash
set -eu
D=/root/e2e/L6/smr46
rm -rf "$D/out" && mkdir -p "$D/out"

qretry() {
  local n=0
  while [ ! -S /var/run/qubesd.sock ]; do sleep 2; done
  until "$@"; do
    n=$((n+1))
    if [ $n -ge 25 ]; then return 1; fi
    sleep 3
  done
}

cleanup() {
  for vm in e2e-l6-sgood e2e-l6-sbad e2e-l6-sfw e2e-l6-snet; do
    qvm-kill "$vm" 2>/dev/null || true
    qretry qvm-remove -f "$vm" 2>/dev/null || true
  done
}
trap cleanup EXIT

{
  echo "date_utc: $(date -u +%FT%TZ)"
  echo "pr: mirage/shared-memory-ring#46"
  echo "base_sha: 8278e6ea61c49438831ec1a18793eb9fc3d81c67"
  echo "head_sha: 7b0bbbc2c1129284c507af2135be08cf0d712c35"
  echo "unikernel_harness: mirage/qubes-mirage-firewall 1c582c8"
  echo "dom0_uname: $(uname -r)"
  xl info | grep -E "xen_version"
  rpm -q qubes-core-dom0 xen-hypervisor
} | tee "$D/out/versions.txt"

for vm in e2e-l6-sgood e2e-l6-sbad e2e-l6-sfw e2e-l6-snet; do
  qvm-kill "$vm" 2>/dev/null || true
  qvm-remove -f "$vm" 2>/dev/null || true
done

qretry qvm-create --class AppVM --template fedora-44-xfce --label red \
  --property netvm="" --property provides_network=True \
  --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-l6-snet

qretry qvm-create --class StandaloneVM --label green \
  --property kernel=e2e-l6-smr-base --property virt_mode=pvh \
  --property memory=64 --property maxmem=64 --property vcpus=1 \
  --property netvm=e2e-l6-snet --property provides_network=True \
  --property audiovm="" --property guivm="" \
  e2e-l6-sfw
qretry qvm-features e2e-l6-sfw qubes-firewall 1
qretry qvm-features e2e-l6-sfw no-default-kernelopts 1
qretry qvm-features e2e-l6-sfw skip-update 1
qretry qvm-prefs e2e-l6-sfw kernelopts ""

qretry qvm-create --class AppVM --template fedora-44-xfce --label yellow \
  --property netvm=e2e-l6-sfw --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-l6-sgood

qretry qvm-create --class AppVM --template fedora-44-xfce --label black \
  --property netvm=e2e-l6-sfw --property memory=450 --property maxmem=600 --property vcpus=1 \
  --property kernelopts="nopat module_blacklist=xen_netfront" \
  e2e-l6-sbad

qretry qvm-start e2e-l6-snet
qvm-run -p -u root e2e-l6-snet "rpm -q gcc python3 xen-runtime; uname -r" | tee -a "$D/out/versions.txt"
qvm-run -p -u root e2e-l6-snet "cat > /root/net_responder.py" < "$D/net_responder.py"
qvm-run -p -u root e2e-l6-snet "cat > /root/sniff_pcap.py" < "$D/sniff_pcap.py"
qvm-run -p -u root e2e-l6-snet "cat > /root/smr46_inject_front.c && gcc -O2 -Wall -Wextra -Werror -o /root/smr46_inject_front /root/smr46_inject_front.c" < "$D/smr46_inject_front.c"
qvm-run -p -u root e2e-l6-snet "(setsid python3 /root/net_responder.py > /root/resp.log 2>&1 < /dev/null &)"
sleep 2

for pass in base head; do
  kname="e2e-l6-smr-$pass"
  odir="$D/out/back-$pass"
  mkdir -p "$odir"
  echo "================ Ring.Rpc.Back PASS: $pass ($kname) $(date -u +%FT%TZ) ================" | tee "$odir/run.txt"
  qvm-kill e2e-l6-sgood e2e-l6-sbad e2e-l6-sfw 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-l6-sfw kernel "$kname"
  CON=/var/log/xen/console/guest-e2e-l6-sfw.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)

  qretry qvm-start e2e-l6-sfw
  xl list -l e2e-l6-sfw | grep -m1 "\"kernel\"" | tee -a "$odir/run.txt"
  sha256sum "/var/lib/qubes/vm-kernels/$kname/vmlinuz" | tee -a "$odir/run.txt"

  qretry qvm-start e2e-l6-sgood
  qretry qvm-start e2e-l6-sbad
  qvm-run -p -u root e2e-l6-sgood "cat > /root/good_client_probe.py" < "$D/good_client_probe.py"
  qvm-run -p -u root e2e-l6-sbad "cat > /root/smr46_peer.c && gcc -O2 -Wall -Wextra -Werror -o /root/smr46_peer /root/smr46_peer.c" < "$D/smr46_peer.c"

  qvm-run -p -u root e2e-l6-snet "pkill -f sniff_pcap.py || true; (setsid python3 /root/sniff_pcap.py any 24 /root/net.pcap /root/net.txt > /root/sniff.log 2>&1 < /dev/null &)"
  sleep 1

  echo "--- 1. Baseline innocent client traffic BEFORE ring corruption ---" | tee -a "$odir/run.txt"
  qvm-run -p -u root e2e-l6-sgood "python3 /root/good_client_probe.py before_attack" | tee -a "$odir/run.txt"
  xl list e2e-l6-sfw | tee -a "$odir/run.txt"

  echo "--- 2. Hostile peer e2e-l6-sbad sends 3 valid TX requests then bogus req_prod=1 (< req_cons=3) ---" | tee -a "$odir/run.txt"
  qvm-run -p -u root e2e-l6-sbad "/root/smr46_peer front 1" | tee -a "$odir/run.txt"
  sleep 1

  echo "--- 3. Firewall state after bogus req_prod ---" | tee -a "$odir/run.txt"
  xl list e2e-l6-sfw >> "$odir/run.txt" 2>&1 || echo "FIREWALL_DOMAIN_CRASHED_DEAD" >> "$odir/run.txt"
  tail -n 2 "$odir/run.txt"

  echo "--- 4. Innocent client traffic AFTER ring corruption ---" | tee -a "$odir/run.txt"
  qvm-run -p -u root e2e-l6-sgood "python3 /root/good_client_probe.py after_attack" | tee -a "$odir/run.txt"

  for i in $(seq 1 25); do
    if ! qvm-run -p -u root e2e-l6-snet "pgrep -f sniff_pcap.py" >/dev/null 2>&1; then break; fi
    sleep 1
  done
  qvm-run -p -u root e2e-l6-snet "cat /root/net.pcap" > "$odir/netvm.pcap"
  qvm-run -p -u root e2e-l6-snet "cat /root/net.txt" > "$odir/netvm.txt"
  tail -n +$((N0+1)) "$CON" > "$odir/fw-console.txt"
  echo "--- 5. Firewall console (tail) ---" | tee -a "$odir/run.txt"
  tail -n 15 "$odir/fw-console.txt" | tee -a "$odir/run.txt"
done

qvm-kill e2e-l6-sgood e2e-l6-sbad 2>/dev/null || true
for pass in base head; do
  kname="e2e-l6-smr-$pass"
  odir="$D/out/front-$pass"
  mkdir -p "$odir"
  echo "================ Ring.Rpc.Front PASS: $pass ($kname) $(date -u +%FT%TZ) ================" | tee "$odir/run.txt"
  qvm-kill e2e-l6-sfw 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-l6-sfw kernel "$kname"
  CON=/var/log/xen/console/guest-e2e-l6-sfw.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)
  qretry qvm-start e2e-l6-sfw
  sleep 2
  FW_DOMID=$(xl domid e2e-l6-sfw)
  echo "fw_domid=$FW_DOMID" | tee -a "$odir/run.txt"
  qvm-run -p -u root e2e-l6-snet "/root/smr46_inject_front $FW_DOMID 0xfffffff0" | tee -a "$odir/run.txt"
  sleep 1
  xl list e2e-l6-sfw >> "$odir/run.txt" 2>&1 || echo "FIREWALL_DOMAIN_CRASHED_DEAD" >> "$odir/run.txt"
  tail -n +$((N0+1)) "$CON" > "$odir/fw-console.txt"
  echo "--- Firewall console (tail) ---" | tee -a "$odir/run.txt"
  tail -n 15 "$odir/fw-console.txt" | tee -a "$odir/run.txt"
done
rm -rf /var/lib/qubes/vm-kernels/e2e-l6-smr-base /var/lib/qubes/vm-kernels/e2e-l6-smr-head
