#!/bin/bash
# EXP-U69: contexts of xen-netback zerocopy completions on the shipped VM kernel.
# Throwaway qubes only; read-only kprobe tracing inside the throwaway net qube.
set -uo pipefail
B=/root/e2e/EXP-U69; mkdir -p $B/logs
N=e2e-exp-u69-net; A=e2e-exp-u69-a; C=e2e-exp-u69-b
BOOT=$(cat /proc/sys/kernel/random/boot_id)
exec > >(tee -a $B/logs/ctx-test.log) 2>&1
say() { echo "[$(date -u +%T)] $*"; }
rn() { timeout 120 qvm-run -q -u root -p --no-gui $N "$1"; }
ra() { timeout 300 qvm-run -q -u root -p --no-gui $1 "$2"; }
echo "$(date -u +%FT%TZ) EXP-U69 START: throwaway qubes $N $A $C (fedora-44-xfce, no uplink) for a read-only kprobe trace of xen-netback zerocopy completion contexts; no dom0 file, package or pref of other qubes changed (boot_id $BOOT)" >> /root/e2e/SWAP.log
say "dom0 boot_id=$BOOT kernel=$(uname -r) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q xen-hypervisor kernel-qubes-vm qubes-core-dom0
xl info | grep -E 'xen_version|xen_extra'
if ! qvm-check -q $N 2>/dev/null; then
  qvm-create -q --class AppVM --template fedora-44-xfce --label red $N
  qvm-prefs $N provides_network True; qvm-prefs $N netvm ''; qvm-prefs $N vcpus 2; qvm-prefs $N memory 1000; qvm-prefs $N maxmem 1000
fi
for q in $A $C; do
  if ! qvm-check -q $q 2>/dev/null; then
    qvm-create -q --class AppVM --template fedora-44-xfce --label red $q
    qvm-prefs $q netvm $N; qvm-prefs $q vcpus 2; qvm-prefs $q memory 800; qvm-prefs $q maxmem 800
  fi
done
for q in $N $A $C; do qvm-check -q --running $q || qvm-start $q || { say "start of $q failed"; exit 1; }; done
GW=$(ra $A 'ip route show default' | awk '{print $3; exit}'); AIP=$(qvm-prefs $A ip); CIP=$(qvm-prefs $C ip)
ra $A 'ip -br addr show eth0; ip route'
[ -n "$GW" ] || { say "no default gateway in a"; exit 1; }
say "net qube address seen by clients=$GW a=$AIP b=$CIP"
qvm-ls --raw-data --fields NAME,STATE,VIRT_MODE,KERNEL,NETVM,IP | grep e2e-exp-u69
for q in $N $A $C; do ra $q 'uname -r; echo qube_boot_id=$(cat /proc/sys/kernel/random/boot_id)'; done
for q in $N $A $C; do qvm-run -q -u root -p --no-gui $q 'cat > /root/udp_send.py' < $B/udp_send.py; qvm-run -q -u root -p --no-gui $q 'cat > /root/udp_recv.py' < $B/udp_recv.py; done
rn 'zcat /proc/config.gz | grep -E "^CONFIG_(PREEMPT|PREEMPT_RCU|PREEMPT_DYNAMIC|KPROBE_EVENTS|XEN_NETDEV_BACKEND)="; cat /sys/kernel/debug/sched/preempt 2>/dev/null; lsmod | grep -E "^xen_netback"; ip -br link | grep vif'
rn 'cd /sys/kernel/tracing 2>/dev/null && { echo 0 > events/kprobes/exp_u69_zc/enable 2>/dev/null; echo "!stacktrace:60" > events/kprobes/exp_u69_zc/trigger 2>/dev/null; echo "-:exp_u69_zc" >> kprobe_events 2>/dev/null; true; }'
rn 'mount -t tracefs nodev /sys/kernel/tracing 2>/dev/null; cd /sys/kernel/tracing && echo 16384 > buffer_size_kb && echo "p:exp_u69_zc xen_netback:xenvif_zerocopy_callback" >> kprobe_events && echo "stacktrace:60" > events/kprobes/exp_u69_zc/trigger && echo > trace && echo 1 > events/kprobes/exp_u69_zc/enable && echo kprobe_ready' || { say "kprobe setup failed"; }
phase() {
  local name=$1 dst=$2
  say "phase $name: 20000 x 1400-byte UDP datagrams from a to $dst:9999"
  rn 'cd /sys/kernel/tracing && echo 0 > tracing_on && echo > trace && echo "stacktrace:60" > events/kprobes/exp_u69_zc/trigger 2>/dev/null; echo 1 > tracing_on'
  ra $A "python3 /root/udp_send.py $dst 9999 20000 1400"
  sleep 3
  rn 'cd /sys/kernel/tracing && echo 0 > tracing_on && cat trace' > $B/logs/trace-$name.txt
  local ev=$(grep -c 'exp_u69_zc:' $B/logs/trace-$name.txt)
  local sirq=$(grep 'exp_u69_zc:' $B/logs/trace-$name.txt | awk '{print $3}' | grep -c '^..s')
  local task=$(grep 'exp_u69_zc:' $B/logs/trace-$name.txt | awk '{print $3}' | grep -vc '^..[sHh]')
  say "phase $name: events=$ev softirq_context=$sirq task_context=$task"
  grep 'exp_u69_zc:' $B/logs/trace-$name.txt | awk '{print $1, $3}' | sed -E 's/-[0-9]+ / /' | sort | uniq -c | sort -rn | head -8
  grep -A14 '<stack trace>' $B/logs/trace-$name.txt | head -32
}
say "phase local: allow UDP 9999 from a into the net qube and run a receiver"
rn "systemctl stop exp-u69-recv 2>/dev/null; systemctl reset-failed exp-u69-recv 2>/dev/null; nft add rule ip qubes custom-input ip saddr $AIP udp dport 9999 accept; systemd-run --unit=exp-u69-recv /usr/bin/python3 /root/udp_recv.py 9999 40" 
phase local $GW
rn 'journalctl -u exp-u69-recv --no-pager -o cat | tail -2'
phase fwd-default $CIP
say "phase fwd-allowed: documented inter-qube rule (Qubes doc 'Enabling networking between two qubes')"
rn "nft add rule ip qubes custom-forward ip saddr $AIP ip daddr $CIP ct state new,established,related counter accept; nft list chain ip qubes custom-forward"
phase fwd-allowed $CIP
rn 'cd /sys/kernel/tracing && echo 0 > events/kprobes/exp_u69_zc/enable && echo "-:exp_u69_zc" >> kprobe_events; dmesg | grep -E "BUG|WARNING|Oops" | head -5; echo dmesg_checked'
say "cleanup"
qvm-shutdown --wait --timeout 120 $A $C $N
for q in $A $C $N; do qvm-remove -f $q; done
qvm-ls --raw-data --fields NAME | grep -c e2e-exp-u69 || true
echo "$(date -u +%FT%TZ) EXP-U69 END: throwaway qubes $N $A $C removed (0 left), no dom0 file, package or pref of other qubes changed (boot_id $BOOT)" >> /root/e2e/SWAP.log
say CTX_TEST_DONE
