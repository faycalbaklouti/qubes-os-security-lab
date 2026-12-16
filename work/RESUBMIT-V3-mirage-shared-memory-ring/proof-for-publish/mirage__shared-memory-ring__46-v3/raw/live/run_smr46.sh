#!/bin/bash
set -eu
D=/root/e2e/R46/smr46-r5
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
  for vm in e2e-r46-sgood e2e-r46-sbad e2e-r46-sfw e2e-r46-snet; do
    qvm-kill "$vm" 2>/dev/null || true
    qretry qvm-remove -f "$vm" 2>/dev/null || true
  done
}
trap cleanup EXIT

{
  echo "date_utc: $(date -u +%FT%TZ)"
  echo "pr: mirage/shared-memory-ring#46"
  echo "base_sha: 8278e6ea61c49438831ec1a18793eb9fc3d81c67"
  echo "new_sha: d3dfeaf00ffaa65daa27a633a674c002a3a4c79c (tree 4bff1561946893a26355b72c462ebe8cc461e6b9)"
  echo "host: $(hostname -s) boot_id: $(cat /proc/sys/kernel/random/boot_id)"
  echo "ksm_run: $(cat /sys/kernel/mm/ksm/run)"
  echo "unikernel_harness: mirage/qubes-mirage-firewall 1c582c8"
  echo "dom0_uname: $(uname -r)"
  xl info | grep -E "xen_version"
  rpm -q qubes-core-dom0 xen-hypervisor
} | tee "$D/out/versions.txt"

for vm in e2e-r46-sgood e2e-r46-sbad e2e-r46-sfw e2e-r46-snet; do
  qvm-kill "$vm" 2>/dev/null || true
  qvm-remove -f "$vm" 2>/dev/null || true
done

qretry qvm-create --class AppVM --template fedora-44-xfce --label red \
  --property netvm="" --property provides_network=True \
  --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-r46-snet

qretry qvm-create --class StandaloneVM --label green \
  --property kernel=e2e-r46-smr-base --property virt_mode=pvh \
  --property memory=64 --property maxmem=64 --property vcpus=1 \
  --property netvm=e2e-r46-snet --property provides_network=True \
  --property audiovm="" --property guivm="" \
  e2e-r46-sfw
qretry qvm-features e2e-r46-sfw qubes-firewall 1
qretry qvm-features e2e-r46-sfw no-default-kernelopts 1
qretry qvm-features e2e-r46-sfw skip-update 1
qretry qvm-prefs e2e-r46-sfw kernelopts ""

qretry qvm-create --class AppVM --template fedora-44-xfce --label yellow \
  --property netvm=e2e-r46-sfw --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-r46-sgood

qretry qvm-create --class AppVM --template fedora-44-xfce --label black \
  --property netvm=e2e-r46-sfw --property memory=450 --property maxmem=600 --property vcpus=1 \
  --property kernelopts="nopat module_blacklist=xen_netfront" \
  e2e-r46-sbad

qretry qvm-start e2e-r46-snet
qvm-run -p -u root e2e-r46-snet "rpm -q gcc python3 xen-runtime; uname -r" | tee -a "$D/out/versions.txt"
qvm-run -p -u root e2e-r46-snet "cat > /root/net_responder.py" < "$D/net_responder.py"
qvm-run -p -u root e2e-r46-snet "cat > /root/sniff_pcap.py" < "$D/sniff_pcap.py"
qvm-run -p -u root e2e-r46-snet "cat > /root/smr46_inject_front.c && gcc -O2 -Wall -Wextra -Werror -o /root/smr46_inject_front /root/smr46_inject_front.c" < "$D/smr46_inject_front.c"
qvm-run -p -u root e2e-r46-snet "(setsid python3 /root/net_responder.py > /root/resp.log 2>&1 < /dev/null &)"
sleep 2

for pass in base new; do
  kname="e2e-r46-smr-$pass"
  odir="$D/out/back-$pass"
  mkdir -p "$odir"
  echo "================ Ring.Rpc.Back PASS: $pass ($kname) $(date -u +%FT%TZ) ================" | tee "$odir/run.txt"
  qvm-kill e2e-r46-sgood e2e-r46-sbad e2e-r46-sfw 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-r46-sfw kernel "$kname"
  CON=/var/log/xen/console/guest-e2e-r46-sfw.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)

  qretry qvm-start e2e-r46-sfw
  xl list -l e2e-r46-sfw | grep -m1 "\"kernel\"" | tee -a "$odir/run.txt"
  sha256sum "/var/lib/qubes/vm-kernels/$kname/vmlinuz" | tee -a "$odir/run.txt"

  qretry qvm-start e2e-r46-sgood
  qretry qvm-start e2e-r46-sbad
  qvm-run -p -u root e2e-r46-sgood "cat > /root/good_client_probe.py" < "$D/good_client_probe.py"
  qvm-run -p -u root e2e-r46-sbad "cat > /root/smr46_peer.c && gcc -O2 -Wall -Wextra -Werror -o /root/smr46_peer /root/smr46_peer.c" < "$D/smr46_peer.c"

  qvm-run -p -u root e2e-r46-snet "pkill -f sniff_pcap.py || true; (setsid python3 /root/sniff_pcap.py any 24 /root/net.pcap /root/net.txt > /root/sniff.log 2>&1 < /dev/null &)"
  sleep 1

  echo "firewall_domid_before=$(xl domid e2e-r46-sfw)" | tee -a "$odir/run.txt"
  echo "--- 1. Baseline innocent client traffic BEFORE ring corruption ---" | tee -a "$odir/run.txt"
  qvm-run -p -u root e2e-r46-sgood "python3 /root/good_client_probe.py before_attack" | tee -a "$odir/run.txt"
  xl list e2e-r46-sfw | tee -a "$odir/run.txt"

  echo "--- 2. Hostile peer e2e-r46-sbad sends 3 valid TX requests then bogus req_prod=1 (< req_cons=3) ---" | tee -a "$odir/run.txt"
  qvm-run -p -u root e2e-r46-sbad "/root/smr46_peer front 1" | tee -a "$odir/run.txt"
  sleep 1

  echo "--- 3. Firewall state after bogus req_prod ---" | tee -a "$odir/run.txt"
  xl list e2e-r46-sfw >> "$odir/run.txt" 2>&1 || echo "FIREWALL_DOMAIN_CRASHED_DEAD" >> "$odir/run.txt"
  echo "firewall_domid_after=$(xl domid e2e-r46-sfw 2>&1)" >> "$odir/run.txt"
  tail -n 3 "$odir/run.txt"

  echo "--- 4. Innocent client traffic AFTER ring corruption ---" | tee -a "$odir/run.txt"
  qvm-run -p -u root e2e-r46-sgood "python3 /root/good_client_probe.py after_attack" | tee -a "$odir/run.txt"

  for i in $(seq 1 25); do
    if ! qvm-run -p -u root e2e-r46-snet "pgrep -f sniff_pcap.py" >/dev/null 2>&1; then break; fi
    sleep 1
  done
  qvm-run -p -u root e2e-r46-snet "cat /root/net.pcap" > "$odir/netvm.pcap"
  qvm-run -p -u root e2e-r46-snet "cat /root/net.txt" > "$odir/netvm.txt"
  tail -n +$((N0+1)) "$CON" > "$odir/fw-console.txt"
  echo "--- 5. Firewall console (tail) ---" | tee -a "$odir/run.txt"
  tail -n 15 "$odir/fw-console.txt" | tee -a "$odir/run.txt"
done

qvm-kill e2e-r46-sgood e2e-r46-sbad 2>/dev/null || true
for pass in base new; do
  kname="e2e-r46-smr-$pass"
  odir="$D/out/front-$pass"
  mkdir -p "$odir"
  echo "================ Ring.Rpc.Front PASS: $pass ($kname) $(date -u +%FT%TZ) ================" | tee "$odir/run.txt"
  qvm-kill e2e-r46-sfw 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-r46-sfw kernel "$kname"
  CON=/var/log/xen/console/guest-e2e-r46-sfw.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)
  qretry qvm-start e2e-r46-sfw
  sleep 2
  FW_DOMID=$(xl domid e2e-r46-sfw)
  echo "fw_domid=$FW_DOMID" | tee -a "$odir/run.txt"
  qvm-run -p -u root e2e-r46-snet "/root/smr46_inject_front $FW_DOMID 0xfffffff0" | tee -a "$odir/run.txt"
  sleep 3
  xl list e2e-r46-sfw >> "$odir/run.txt" 2>&1 || echo "FIREWALL_DOMAIN_CRASHED_DEAD" >> "$odir/run.txt"
  echo "firewall_domid_after=$(xl domid e2e-r46-sfw 2>&1)" >> "$odir/run.txt"
  tail -n +$((N0+1)) "$CON" > "$odir/fw-console.txt"
  echo "--- Firewall console (tail) ---" | tee -a "$odir/run.txt"
  tail -n 15 "$odir/fw-console.txt" | tee -a "$odir/run.txt"
done
rm -rf /var/lib/qubes/vm-kernels/e2e-r46-smr-base /var/lib/qubes/vm-kernels/e2e-r46-smr-new