#!/bin/bash
# EXP-U34: run the firewall/network regression scripts (L4 lane kit, lane names) on the R4.4 lab with the
# installed packages (core-admin main e4f81ba in dom0, core-agent main 573c5c0 in fedora-44-xfce), one log each.
K=/root/completion-20261212/EXP-U34
mkdir -p $K/logs
cd $K
hdr() {
  echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) nested lab u34 on aws4, KSM on at L0"
  rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor kernel-qubes-vm
}
run() { # $1 log name, rest = command
  local name=$1; shift
  echo "$(date -u +%T) start $name: $*" >> $K/logs/run-net.progress
  { hdr; echo "\$ $*"; "$@"; echo "[script exit $?]"; } > $K/logs/$name.log 2>&1
  echo "$(date -u +%T) end $name" >> $K/logs/run-net.progress
}
run 1000-r44-stock bash $K/admin/sadmin.sh r44-stock 1000
run 999-r44-stock bash $K/admin/sadmin.sh r44-stock 999
run 704-r44-stock bash $K/agent/s704.sh r44-stock fedora-44-xfce e2e-u34-fws
run 710-r44-stock bash $K/agent/s71x.sh r44-stock fedora-44-xfce e2e-u34-fws 710
run 711-r44-stock bash $K/agent/s71x.sh r44-stock fedora-44-xfce e2e-u34-n711s 711
run 705-r44-stock bash $K/agent/s705.sh r44-stock fedora-44-xfce
for vm in e2e-u34-cl e2e-u34-n711s e2e-u34-fws e2e-u34-up e2e-u34-net; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
echo "RUN_NET_DONE $(date -u +%FT%TZ) leftover e2e-u34 qubes: $(qvm-ls --raw-list | grep -c e2e-u34)" >> $K/logs/run-net.progress
