#!/bin/bash
# MV2-T: palainp/qubes-mirage-dnshole main vs #14 on bare-metal host 2 (adapted from lane MV2's run_dnshole.sh).
set -u
D2=/root/e2e/MV2-T/dh; cd $D2; . /root/e2e/MV2-T/fw/common.sh
mkdir -p out
qretry() { local n=0; until [ -S /var/run/qubesd.sock ] && "$@"; do n=$((n+1)); [ $n -ge 30 ] && return 1; sleep 3; done; }
vmexec() { local vm=$1; shift; /usr/lib/qubes/qrexec-client -d "$vm" "root:$*"; }
cleanup_dns() {
  for vm in e2e-mv2t-dcli e2e-mv2t-dns e2e-mv2t-dnet; do qvm-kill "$vm" 2>/dev/null || true; qretry qvm-remove -f "$vm" 2>/dev/null || true; done
  rm -rf /var/lib/qubes/vm-kernels/e2e-mv2t-dns-main /var/lib/qubes/vm-kernels/e2e-mv2t-dns-pr14
}
trap cleanup_dns EXIT
for vm in e2e-mv2t-dcli e2e-mv2t-dns e2e-mv2t-dnet; do qvm-kill "$vm" 2>/dev/null || true; qretry qvm-remove -f "$vm" 2>/dev/null || true; done
(cd bl && tar cf ../tracking.tar tracking.txt)
{
  echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname) ksm_run: $(cat /sys/kernel/mm/ksm/run)"
  echo "date_utc: $(date -u +%FT%TZ)"
  echo "main: 2ea93b74cb2dd6fb74af8bd25fe31c52959c3883   pr14 head: db3cdc8d194674a4f8d15867dfedc92441f60955"
  echo "dom0_uname: $(uname -r)"; xl info | grep -E "xen_version"
  rpm -q qubes-core-dom0 xen-hypervisor
  install_kernel e2e-mv2t-dns-main $D2/dh-main.xen
  install_kernel e2e-mv2t-dns-pr14 $D2/dh-pr14.xen
} | tee "$D2/out/versions.txt"
qretry qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm="" --property provides_network=True --property memory=450 --property maxmem=600 --property vcpus=1 e2e-mv2t-dnet
qretry qvm-create --class StandaloneVM --label green --property virt_mode=pvh --property memory=128 --property maxmem=128 --property vcpus=1 --property netvm=e2e-mv2t-dnet --property provides_network=True --property audiovm="" --property guivm="" e2e-mv2t-dns
qretry qvm-features e2e-mv2t-dns no-default-kernelopts 1
qretry qvm-features e2e-mv2t-dns skip-update 1
qretry qvm-create --class AppVM --template fedora-44-xfce --label yellow --property netvm=e2e-mv2t-dns --property memory=450 --property maxmem=600 --property vcpus=1 e2e-mv2t-dcli
qretry qvm-start e2e-mv2t-dnet
sleep 2
vmexec e2e-mv2t-dnet "rpm -q python3 nftables; uname -r" < /dev/null | tee -a "$D2/out/versions.txt"
vmexec e2e-mv2t-dnet "cat > /root/dnshole_e2e.py" < "$D2/dnshole_e2e.py"
vmexec e2e-mv2t-dnet "cat > /root/sniff_pcap.py" < "$D2/sniff_pcap.py"
vmexec e2e-mv2t-dnet "(setsid python3 /root/dnshole_e2e.py serve > /root/upstream.log 2>&1 < /dev/null &)" < /dev/null
sleep 2
for pass in main pr14 main-pass pr14-pass; do
  case $pass in main*) kname=e2e-mv2t-dns-main;; *) kname=e2e-mv2t-dns-pr14;; esac
  case $pass in *-pass) opts="--pass=true"; mode=pass;; *) opts=""; mode=deny;; esac
  odir="$D2/out/$pass"; rm -rf "$odir" && mkdir -p "$odir"
  echo "================ DNShole PASS: $pass ($kname, kernelopts='$opts') $(date -u +%FT%TZ) ================" | tee "$odir/run.txt"
  qvm-kill e2e-mv2t-dcli e2e-mv2t-dns 2>/dev/null || true
  sleep 1
  qretry qvm-prefs e2e-mv2t-dns kernel "$kname"
  qretry qvm-prefs e2e-mv2t-dns -- kernelopts "$opts"
  qretry qvm-volume import e2e-mv2t-dns:root "$D2/tracking.tar"
  CON=/var/log/xen/console/guest-e2e-mv2t-dns.log
  N0=$(wc -l < "$CON" 2>/dev/null || echo 0)
  qretry qvm-start e2e-mv2t-dns
  xl list -l e2e-mv2t-dns | grep -m1 "\"kernel\"" | tee -a "$odir/run.txt"
  echo "kernelopts: '$(qvm-prefs e2e-mv2t-dns kernelopts)'" | tee -a "$odir/run.txt"
  sha256sum "/var/lib/qubes/vm-kernels/$kname/vmlinuz" | tee -a "$odir/run.txt"
  sleep 2
  DNS_DOMID=$(xl domid e2e-mv2t-dns)
  DNS_MAC=$(qretry qvm-prefs e2e-mv2t-dns mac)
  # dnshole sends upstream frames to its own vif MAC (Eth.mac uplink); rewrite it in the Linux test netvm, same for both builds (as in lane MV2)
  vmexec e2e-mv2t-dnet "ip link set dev vif${DNS_DOMID}.0 promisc on; nft delete table netdev macfix 2>/dev/null || true; nft add table netdev macfix && nft 'add chain netdev macfix ing { type filter hook ingress device vif"${DNS_DOMID}".0 priority -500; }' && nft add rule netdev macfix ing ether daddr ${DNS_MAC} ether daddr set fe:ff:ff:ff:ff:ff meta pkttype set host" < /dev/null
  qretry qvm-start e2e-mv2t-dcli
  sleep 2
  CLI_IP=$(qretry qvm-prefs e2e-mv2t-dcli ip)
  echo "client_ip=$CLI_IP dns_domid=$DNS_DOMID" | tee -a "$odir/run.txt"
  vmexec e2e-mv2t-dcli "cat > /root/dnshole_e2e.py" < "$D2/dnshole_e2e.py"
  vmexec e2e-mv2t-dcli "cat > /root/sniff_pcap.py" < "$D2/sniff_pcap.py"
  vmexec e2e-mv2t-dcli "for _ in 1 2 3 4 5 6 7 8 9 10; do ip route | grep -q default && break; sleep 1; done" < /dev/null
  vmexec e2e-mv2t-dnet "rm -f /root/up.pcap /root/up.txt /root/sniff.done; (setsid sh -c 'python3 /root/sniff_pcap.py vif${DNS_DOMID}.0 40 /root/up.pcap /root/up.txt > /root/sniff.log 2>&1; touch /root/sniff.done' > /dev/null 2>&1 < /dev/null &)" < /dev/null
  vmexec e2e-mv2t-dcli "rm -f /root/cli.pcap /root/cli.txt /root/sniff.done; (setsid sh -c 'python3 /root/sniff_pcap.py eth0 40 /root/cli.pcap /root/cli.txt > /root/sniff.log 2>&1; touch /root/sniff.done' > /dev/null 2>&1 < /dev/null &)" < /dev/null
  sleep 1
  echo "capture started; probe starts at $(date -u +%T.%N | cut -c1-12)" | tee -a "$odir/run.txt"
  vmexec e2e-mv2t-dcli "python3 /root/dnshole_e2e.py probe 10.137.0.250 $mode" < /dev/null | tee -a "$odir/run.txt"
  for i in $(seq 1 45); do vmexec e2e-mv2t-dnet "test -f /root/sniff.done" < /dev/null >/dev/null 2>&1 && break; sleep 1; done
  for i in $(seq 1 10); do vmexec e2e-mv2t-dcli "test -f /root/sniff.done" < /dev/null >/dev/null 2>&1 && break; sleep 1; done
  vmexec e2e-mv2t-dnet "cat /root/up.pcap" < /dev/null > "$odir/uplink.pcap"
  vmexec e2e-mv2t-dnet "cat /root/up.txt" < /dev/null > "$odir/uplink.txt"
  vmexec e2e-mv2t-dcli "cat /root/cli.pcap" < /dev/null > "$odir/client.pcap"
  vmexec e2e-mv2t-dcli "cat /root/cli.txt" < /dev/null > "$odir/client.txt"
  tail -n +$((N0+1)) "$CON" > "$odir/dnshole-console.txt"
  echo "--- uplink.txt (packets leaving dnshole toward upstream) ---" | tee -a "$odir/run.txt"
  cat "$odir/uplink.txt" | tee -a "$odir/run.txt"
  echo "--- dnshole-console.txt (last 35 lines) ---" | tee -a "$odir/run.txt"
  tail -n 35 "$odir/dnshole-console.txt" | tee -a "$odir/run.txt"
done
echo DH-RUN-DONE
