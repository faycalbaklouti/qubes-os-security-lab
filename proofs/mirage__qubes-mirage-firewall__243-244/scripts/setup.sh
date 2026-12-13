#!/bin/bash
# MV2-T setup on bare-metal host 2 dom0: kernels and throwaway qubes for both topologies.
set -u
D=/root/e2e/MV2-T/fw; cd $D; . ./common.sh
mkdir -p out
{
  echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname) ksm_run: $(cat /sys/kernel/mm/ksm/run)"
  echo "date_utc: $(date -u +%FT%TZ)"; echo "dom0_uname: $(uname -r)"; xl info | grep -E 'xen_version|xen_extra'
  rpm -q qubes-core-dom0 qubes-core-dom0-linux xen-hypervisor qubes-core-qrexec-dom0 qubes-db-dom0 qubes-template-fedora-44-xfce 2>&1
  for k in main pr243 pr244 base; do install_kernel e2e-mv2t-$k $D/fw-$k.xen; done
} | tee out/versions.txt
for vm in e2e-mv2t-cli e2e-mv2t-cli2 e2e-mv2t-gw e2e-mv2t-fw e2e-mv2t-fw2 e2e-mv2t-net; do qvm-kill $vm 2>/dev/null; qvm-remove -f $vm 2>/dev/null; done
# normal topology: client -> mirage firewall -> netvm without uplink (stands in for sys-net)
qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm="" --property provides_network=True --property memory=400 --property maxmem=400 e2e-mv2t-net
qvm-create --class StandaloneVM --label green --property virt_mode=pvh --property memory=64 --property maxmem=64 --property vcpus=1 --property netvm=e2e-mv2t-net --property provides_network=True --property kernel=e2e-mv2t-main --property kernelopts="" e2e-mv2t-fw
qvm-features e2e-mv2t-fw qubes-firewall 1; qvm-features e2e-mv2t-fw no-default-kernelopts 1; qvm-features e2e-mv2t-fw skip-update 1
qvm-create --class AppVM --template fedora-44-xfce --label yellow --property netvm=e2e-mv2t-fw --property memory=400 --property maxmem=400 e2e-mv2t-cli
# flip topology (README "Configure firewall with OpenBSD-like netvm"): client -> mirage <- gateway qube
qvm-create --class StandaloneVM --label green --property virt_mode=pvh --property memory=64 --property maxmem=64 --property vcpus=1 --property netvm="" --property provides_network=True --property kernel=e2e-mv2t-main --property kernelopts="" e2e-mv2t-fw2
qvm-features e2e-mv2t-fw2 qubes-firewall 1; qvm-features e2e-mv2t-fw2 no-default-kernelopts 1; qvm-features e2e-mv2t-fw2 skip-update 1
qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm=e2e-mv2t-fw2 --property memory=400 --property maxmem=400 e2e-mv2t-gw
qvm-create --class AppVM --template fedora-44-xfce --label yellow --property netvm=e2e-mv2t-fw2 --property memory=400 --property maxmem=400 e2e-mv2t-cli2
X=$(qvm-prefs e2e-mv2t-fw2 ip); Y=$(qvm-prefs e2e-mv2t-gw ip)
echo "$X" > flip-fwip
qvm-prefs e2e-mv2t-fw2 -- kernelopts "--ipv4=$X --ipv4-gw=$Y"
echo "flip: e2e-mv2t-fw2 netvm='$(qvm-prefs e2e-mv2t-fw2 netvm)' kernelopts='$(qvm-prefs e2e-mv2t-fw2 kernelopts)'; gateway e2e-mv2t-gw ip=$Y netvm=$(qvm-prefs e2e-mv2t-gw netvm); client e2e-mv2t-cli2 ip=$(qvm-prefs e2e-mv2t-cli2 ip)" | tee -a out/versions.txt
echo "normal: e2e-mv2t-fw ip=$(qvm-prefs e2e-mv2t-fw ip) netvm=$(qvm-prefs e2e-mv2t-fw netvm); client e2e-mv2t-cli ip=$(qvm-prefs e2e-mv2t-cli ip)" | tee -a out/versions.txt
qvm-start e2e-mv2t-net
. ./topo.sh normal; netprep | tee -a out/versions.txt
qvm-run -p -u root e2e-mv2t-net 'rpm -q python3 curl iputils nftables; uname -r' | tee -a out/versions.txt
echo SETUP-DONE
