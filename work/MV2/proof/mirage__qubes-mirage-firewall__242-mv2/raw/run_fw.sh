#!/bin/bash
# MV2: mirage/qubes-mirage-firewall#242 reduced branch, bare-metal host dom0.
set -u
D=/root/e2e/MV2/fw; cd $D; . ../common.sh
mkdir -p out
{
  echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname) ksm_run: $(cat /sys/kernel/mm/ksm/run)"
  echo "date_utc: $(date -u +%FT%TZ)"; echo "dom0_uname: $(uname -r)"; xl info | grep xen_version
  rpm -q qubes-core-dom0 xen-hypervisor qubes-core-qrexec-dom0 qubes-db-dom0
  install_kernel e2e-mv2-fw-base $D/fw-base.xen
  install_kernel e2e-mv2-fw-new $D/fw-new.xen
} | tee out/versions.txt
for vm in e2e-mv2-fclient e2e-mv2-ffw e2e-mv2-fnet; do qvm-kill $vm 2>/dev/null; qvm-remove -f $vm 2>/dev/null; done
qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm="" --property provides_network=True --property memory=400 --property maxmem=400 e2e-mv2-fnet
qvm-create --class StandaloneVM --label green --property virt_mode=pvh --property memory=64 --property maxmem=64 --property vcpus=1 --property netvm=e2e-mv2-fnet --property provides_network=True --property kernel=e2e-mv2-fw-base --property kernelopts="" e2e-mv2-ffw
qvm-features e2e-mv2-ffw qubes-firewall 1; qvm-features e2e-mv2-ffw no-default-kernelopts 1; qvm-features e2e-mv2-ffw skip-update 1
qvm-create --class AppVM --template fedora-44-xfce --label yellow --property netvm=e2e-mv2-ffw --property memory=400 --property maxmem=400 e2e-mv2-fclient
qvm-start e2e-mv2-fnet
for f in responder.py sniff.py net-prep.sh; do qvm-run -p -u root e2e-mv2-fnet "cat > /root/$f" < $f; done
qvm-run -p -u root e2e-mv2-fnet 'sh /root/net-prep.sh' | tee -a out/versions.txt
qvm-run -p -u root e2e-mv2-fnet 'rpm -q python3 curl; uname -r' | tee -a out/versions.txt
. ./probes.env
for k in base new; do
  ./case.sh e2e-mv2-fw-$k A-238-$k rules-A 0 $PROBES_A
  ./case.sh e2e-mv2-fw-$k B-dnsdown-$k rules-B 1 $PROBES_B
  ./case.sh e2e-mv2-fw-$k C-normal-$k - 0 $PROBES_C
  ./reload.sh C-normal-$k
done
qvm-shutdown --wait --force e2e-mv2-fclient e2e-mv2-ffw e2e-mv2-fnet
for vm in e2e-mv2-fclient e2e-mv2-ffw e2e-mv2-fnet; do qvm-remove -f $vm; done
rm -rf /var/lib/qubes/vm-kernels/e2e-mv2-fw-base /var/lib/qubes/vm-kernels/e2e-mv2-fw-new
echo FW-RUN-DONE
