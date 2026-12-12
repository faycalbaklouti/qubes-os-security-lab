#!/bin/bash
set -eu
D2=/root/e2e/MV2/dh
mkdir -p "$D2/out"
sha256sum /var/lib/qubes/vm-kernels/e2e-mv2-dns-base/vmlinuz /var/lib/qubes/vm-kernels/e2e-mv2-dns-new/vmlinuz

qretry() {
  local n=0
  until [ -S /var/run/qubesd.sock ] && "$@"; do
    n=$((n+1))
    if [ $n -ge 30 ]; then return 1; fi
    sleep 3
  done
}
vmexec() {
  local vm=$1; shift
  /usr/lib/qubes/qrexec-client -d "$vm" "root:$*"
}

cleanup_dns() {
  for vm in e2e-mv2-dcli e2e-mv2-dns e2e-mv2-dnet; do
    qvm-kill "$vm" 2>/dev/null || true
    qretry qvm-remove -f "$vm" 2>/dev/null || true
  done
}
trap cleanup_dns EXIT

for vm in e2e-mv2-dcli e2e-mv2-dns e2e-mv2-dnet; do
  qvm-kill "$vm" 2>/dev/null || true
  qretry qvm-remove -f "$vm" 2>/dev/null || true
done

{
  echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname)"
  echo "date_utc: $(date -u +%FT%TZ)"
  echo "pr: palainp/qubes-mirage-dnshole#13 (MV2 smaller alternative mv2/dns-before-nat)"
  echo "base_sha: 2ea93b74cb2dd6fb74af8bd25fe31c52959c3883"
  echo "new_sha: 38ebeb2"
  echo "dom0_uname: $(uname -r)"
  echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
  xl info | grep -E "xen_version"
  rpm -q qubes-core-dom0 xen-hypervisor
} | tee "$D2/out/versions.txt"

qretry qvm-create --class AppVM --template fedora-44-xfce --label red \
  --property netvm="" --property provides_network=True \
  --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-mv2-dnet

qretry qvm-create --class StandaloneVM --label green \
  --property virt_mode=pvh --property memory=128 --property maxmem=128 --property vcpus=1 \
  --property netvm=e2e-mv2-dnet --property provides_network=True \
  --property audiovm="" --property guivm="" \
  e2e-mv2-dns
qretry qvm-features e2e-mv2-dns no-default-kernelopts 1
qretry qvm-features e2e-mv2-dns skip-update 1
qretry qvm-prefs e2e-mv2-dns kernelopts ""

qretry qvm-create --class AppVM --template fedora-44-xfce --label yellow \
  --property netvm=e2e-mv2-dns \
  --property memory=450 --property maxmem=600 --property vcpus=1 \
  e2e-mv2-dcli

qretry qvm-start e2e-mv2-dnet
sleep 2
vmexec e2e-mv2-dnet "rpm -q python3 nftables; uname -r" < /dev/null | tee -a "$D2/out/versions.txt"
vmexec e2e-mv2-dnet "cat > /root/dnshole_e2e.py" < "$D2/dnshole_e2e.py"
vmexec e2e-mv2-dnet "cat > /root/sniff_pcap.py" < "$D2/sniff_pcap.py"
vmexec e2e-mv2-dnet "(setsid python3 /root/dnshole_e2e.py serve > /root/upstream.log 2>&1 < /dev/null &)" < /dev/null
sleep 2

for pass in base new; do
  kname="e2e-mv2-dns-$pass"
  odir="$D2/out/$pass"
  rm -rf "$odir" && mkdir -p "$odir"
  echo "================ DNShole PASS: $pass ($kname) $(date -u +%FT%TZ) ================" | tee "$odir/run.txt"
  qvm-kill e2e-mv2-dcli e2e-mv2-dns 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-mv2-dns kernel "$kname"
  qretry qvm-volume import e2e-mv2-dns:root "$D2/tracking.tar"

  CON=/var/log/xen/console/guest-e2e-mv2-dns.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)

  qretry qvm-start e2e-mv2-dns
  xl list -l e2e-mv2-dns | grep -m1 "\"kernel\"" | tee -a "$odir/run.txt"
  sha256sum "/var/lib/qubes/vm-kernels/$kname/vmlinuz" | tee -a "$odir/run.txt"
  sleep 2
  DNS_DOMID=$(xl domid e2e-mv2-dns)
  DNS_MAC=$(qretry qvm-prefs e2e-mv2-dns mac)
  # qubes-mirage-dnshole sends upstream frames to ~dst:(Eth.mac uplink) (= its vif MAC 00:16:3e:5e:6c:00); align netback vif MAC so Linux delivers frames to ip_rcv
  vmexec e2e-mv2-dnet "ip link set dev vif${DNS_DOMID}.0 promisc on; nft delete table netdev macfix 2>/dev/null || true; nft add table netdev macfix && nft 'add chain netdev macfix ing { type filter hook ingress device vif"${DNS_DOMID}".0 priority -500; }' && nft add rule netdev macfix ing ether daddr ${DNS_MAC} ether daddr set fe:ff:ff:ff:ff:ff meta pkttype set host" < /dev/null

  qretry qvm-start e2e-mv2-dcli
  sleep 2
  CLI_IP=$(qretry qvm-prefs e2e-mv2-dcli ip)
  echo "client_ip=$CLI_IP dns_domid=$DNS_DOMID" | tee -a "$odir/run.txt"
  vmexec e2e-mv2-dcli "cat > /root/dnshole_e2e.py" < "$D2/dnshole_e2e.py"
  vmexec e2e-mv2-dcli "cat > /root/sniff_pcap.py" < "$D2/sniff_pcap.py"
  vmexec e2e-mv2-dcli "for _ in 1 2 3 4 5 6 7 8 9 10; do ip route | grep -q default && break; sleep 1; done" < /dev/null

  vmexec e2e-mv2-dnet "rm -f /root/up.pcap /root/up.txt /root/sniff.done; (setsid sh -c 'python3 /root/sniff_pcap.py vif${DNS_DOMID}.0 28 /root/up.pcap /root/up.txt > /root/sniff.log 2>&1; touch /root/sniff.done' < /dev/null &)" < /dev/null
  vmexec e2e-mv2-dcli "rm -f /root/cli.pcap /root/cli.txt /root/sniff.done; (setsid sh -c 'python3 /root/sniff_pcap.py eth0 28 /root/cli.pcap /root/cli.txt > /root/sniff.log 2>&1; touch /root/sniff.done' < /dev/null &)" < /dev/null
  sleep 1

  vmexec e2e-mv2-dcli "python3 /root/dnshole_e2e.py probe 10.137.0.250" < /dev/null | tee -a "$odir/run.txt"

  for i in $(seq 1 25); do
    if vmexec e2e-mv2-dnet "test -f /root/sniff.done" < /dev/null >/dev/null 2>&1; then break; fi
    sleep 1
  done
  for i in $(seq 1 10); do
    if vmexec e2e-mv2-dcli "test -f /root/sniff.done" < /dev/null >/dev/null 2>&1; then break; fi
    sleep 1
  done

  vmexec e2e-mv2-dnet "cat /root/up.pcap" < /dev/null > "$odir/uplink.pcap"
  vmexec e2e-mv2-dnet "cat /root/up.txt" < /dev/null > "$odir/uplink.txt"
  vmexec e2e-mv2-dcli "cat /root/cli.pcap" < /dev/null > "$odir/client.pcap"
  vmexec e2e-mv2-dcli "cat /root/cli.txt" < /dev/null > "$odir/client.txt"
  tail -n +$((N0+1)) "$CON" > "$odir/dnshole-console.txt"

  echo "--- uplink.txt (packets leaving dnshole toward upstream) ---" | tee -a "$odir/run.txt"
  cat "$odir/uplink.txt" | tee -a "$odir/run.txt"
  echo "--- dnshole-console.txt ---" | tee -a "$odir/run.txt"
  tail -n 35 "$odir/dnshole-console.txt" | tee -a "$odir/run.txt"
done
