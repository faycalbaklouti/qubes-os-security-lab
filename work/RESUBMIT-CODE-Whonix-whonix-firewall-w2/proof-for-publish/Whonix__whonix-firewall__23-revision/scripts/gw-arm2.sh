#!/bin/bash
## usage (dom0): gw-arm2.sh LABEL TRIALS  -- Whonix/whonix-firewall#23 failing restarts on test-gw with captures in
## sys-firewall and sys-net, few qrexec calls per trial; log in /root/kit/LABEL/run.log
set -u
L=$1
N=${2:-3}
OUT=/root/kit/$L
mkdir -p "$OUT"
exec > >(tee "$OUT/run.log") 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
r() { local vm=$1 user=$2; shift 2; echo "\$ qvm-run -p -u $user $vm '$*'"; qvm-run --no-gui -p -u "$user" "$vm" "$*" < /dev/null 2>&1; }
say "Whonix/whonix-firewall#23, arm $L"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-dom0 xen-hypervisor | tr '\n' ' ') kernel=$(uname -r)"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,IP sys-net sys-firewall test-gw test-ws
r test-gw root 'bash /run/kit/gw-info.sh'
for t in $(seq 1 "$N"); do
  T=$L-t$t
  say "trial $t: captures in sys-firewall and sys-net, workstation probe"
  r sys-firewall root "bash /run/kit/cap-start.sh $T"
  r sys-net root "bash /run/kit/netcap-start.sh $T"
  r test-ws root "bash /run/kit/probe-start.sh WS $T"
  say "trial $t: in test-gw: watcher, gateway probe, the failing restart, results, recovery"
  r test-gw root "bash /run/kit/gw-trial.sh $T"
  say "trial $t: stop the workstation probe and the captures"
  r test-ws root "bash /run/kit/probe-stop.sh $T"
  r sys-firewall root "bash /run/kit/cap-stop.sh $T"
  r sys-net root "bash /run/kit/netcap-stop.sh $T"
  qvm-run --no-gui -p -u root sys-firewall "cat /run/kit/$T-probes.pcap" > "$OUT/$T-probes.pcap" 2>/dev/null < /dev/null
  qvm-run --no-gui -p -u root sys-net "cat /run/kit/$T-uplink.pcap" > "$OUT/$T-uplink.pcap" 2>/dev/null < /dev/null
  qvm-run --no-gui -p -u root test-gw "cat /run/kit/out/mon-$T.log" > "$OUT/$T-nft-monitor.log" 2>/dev/null < /dev/null
  qvm-run --no-gui -p -u root sys-firewall "rm -f /run/kit/$T.pcap /run/kit/$T-probes.pcap" < /dev/null
  qvm-run --no-gui -p -u root sys-net "rm -f /run/kit/$T-uplink.pcap" < /dev/null
  say "trial $t: Tor from the workstation after the recovery"
  r test-ws user "curl -s --max-time 120 https://check.torproject.org/api/ip; echo"
done
say "done"
ls -la "$OUT" | sed 1d | awk '{print $5, $9}'
