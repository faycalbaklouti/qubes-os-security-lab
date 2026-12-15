#!/bin/bash
# EXP-U15-ver, finding 01: failing whonix-firewall restart on a real Qubes-Whonix gateway, with packet captures.
# usage: run01.sh LABEL TRIALS [baseline]     (run as root in dom0 of the private lab)
set -u
L=$1; N=${2:-3}; MODE=${3:-fail}
OUT=/root/completion-20261212/EXP-U15-ver/$L; mkdir -p $OUT
exec > >(tee $OUT/run.log) 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
r() { local vm=$1 user=$2; shift 2; echo "\$ qvm-run -p -u $user $vm '$*'"; qvm-run --no-gui -p -u $user $vm "$*" 2>&1; }
say "environment (nested Qubes OS lab under KVM, KSM on at L0)"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) hostname=$(hostname) $(rpm -q qubes-core-dom0 xen-hypervisor | tr '\n' ' ') kernel=$(uname -r)"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,IP sys-net sys-firewall sys-whonix anon-whonix
r sys-whonix root 'bash /run/u15/gw-info.sh'
for t in $(seq 1 $N); do
  T=$L-t$t
  say "trial $t: start captures in sys-firewall and sys-net, and the watchers in sys-whonix"
  r sys-firewall root "bash /run/u15/cap-start.sh $T"
  r sys-net root "bash /run/u15/netcap-start.sh $T"
  r sys-whonix root "bash /run/u15/gw-watch-start.sh $T"
  say "trial $t: start the probes (uid 1000 in sys-whonix and in anon-whonix); 3 s with the firewall healthy"
  r sys-whonix root "bash /run/u15/probe-start.sh GW $T"
  r anon-whonix root "bash /run/u15/probe-start.sh WS $T"
  sleep 3
  if [ "$MODE" = fail ]; then
    say "trial $t: the failing restart"
    r sys-whonix root "bash /run/u15/gw-fail-reload.sh"
    sleep 2
  elif [ "$MODE" = direct ]; then
    say "trial $t: control, the same typo applied with /usr/bin/whonix_firewall directly"
    r sys-whonix root "bash /run/u15/gw-direct-reload.sh"
    sleep 2
  else
    say "trial $t: baseline only, no restart"
    sleep 2
  fi
  say "trial $t: stop the probes; what each side saw"
  r sys-whonix root "bash /run/u15/probe-stop.sh $T"
  r anon-whonix root "bash /run/u15/probe-stop.sh $T"
  r sys-whonix root "bash /run/u15/gw-results.sh $T"
  r sys-firewall root "bash /run/u15/cap-stop.sh $T"
  r sys-net root "bash /run/u15/netcap-stop.sh $T"
  qvm-run --no-gui -p -u root sys-firewall "cat /run/u15/$T-probes.pcap" > $OUT/$T-probes.pcap 2>/dev/null
  qvm-run --no-gui -p -u root sys-firewall "cat /run/u15/$T.pcap" > $OUT/$T-full.pcap 2>/dev/null
  qvm-run --no-gui -p -u root sys-net "cat /run/u15/$T-uplink.pcap" > $OUT/$T-uplink.pcap 2>/dev/null
  qvm-run --no-gui -p -u root sys-whonix "cat /run/u15/out/mon-$T.log" > $OUT/$T-nft-monitor.log 2>/dev/null
  qvm-run --no-gui -p -u root sys-whonix "cat /run/u15/out/probe-$T.json" > $OUT/$T-probe-gateway.json 2>/dev/null
  qvm-run --no-gui -p -u root sys-whonix "cat /run/u15/out/vif-$T.json" > $OUT/$T-workstation-probes-arriving.json 2>/dev/null
  qvm-run --no-gui -p -u root anon-whonix "cat /run/u15/out/probe-$T.json" > $OUT/$T-probe-workstation.json 2>/dev/null
  if [ "$MODE" != baseline ]; then
    say "trial $t: fix the typo, restart (normal successful reload), check Tor from the gateway and the workstation"
    r sys-whonix root "bash /run/u15/gw-recover.sh"
    r anon-whonix user "curl -s --max-time 90 https://check.torproject.org/api/ip; echo"
  fi
done
say "done"; ls -la $OUT | sed 1d | awk '{print $5, $9}'
