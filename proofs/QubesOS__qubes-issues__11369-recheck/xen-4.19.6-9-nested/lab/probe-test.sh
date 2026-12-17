#!/bin/bash
set -u
L=${1:?label}
MODES=${2:-"pvh pv"}
GUEST_EXTRA=${3:-}
OUT=/root/probe/out/$L
mkdir -p "$OUT"
{
  echo "guest_extra=[$GUEST_EXTRA]"
  echo "label=$L date=$(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
  rpm -q xen-hypervisor xen-runtime kernel-qubes-vm
  xl info | grep -E '^(xen_version|xen_commandline|nr_cpus|threads_per_core|virt_caps|xen_scheduler)'
  xl dmesg | grep -E 'CPU Vendor|Unrecognised CPU|has invalid value|unknown!|Xen settings|Support for (HVM|PV)'
} > "$OUT/meta.txt" 2>&1
xl dmesg > "$OUT/xl-dmesg.txt"
K=$(ls -d /var/lib/qubes/vm-kernels/*/ | sort -V | tail -1)
for mode in $MODES; do
  for g in rx tx; do
    cat > "/root/probe/$g-$mode.cfg" <<EOF
name = "probe-$g-$mode"
type = "$mode"
kernel = "${K}vmlinuz"
ramdisk = "/root/probe/probe-initrd.cpio.gz"
extra = "console=hvc0 quiet role=$g secs=20 delay=3 $GUEST_EXTRA"
memory = 256
vcpus = 1
cpus = "1"
on_poweroff = "destroy"
on_crash = "destroy"
EOF
  done
  rm -f "/var/log/xen/console/guest-probe-rx-$mode.log" "/var/log/xen/console/guest-probe-tx-$mode.log"
  xl create "/root/probe/rx-$mode.cfg" > "$OUT/create-rx-$mode.txt" 2>&1
  xl create "/root/probe/tx-$mode.cfg" > "$OUT/create-tx-$mode.txt" 2>&1
  xl vcpu-list > "$OUT/vcpu-list-$mode.txt" 2>&1
  t=0
  while xl list | grep -q -E "probe-(rx|tx)-$mode" && [ $t -lt 300 ]; do sleep 2; t=$((t+2)); done
  xl destroy "probe-rx-$mode" 2>/dev/null; xl destroy "probe-tx-$mode" 2>/dev/null
  cp "/var/log/xen/console/guest-probe-rx-$mode.log" "$OUT/rx-$mode.console" 2>/dev/null
  cp "/var/log/xen/console/guest-probe-tx-$mode.log" "$OUT/tx-$mode.console" 2>/dev/null
  echo "mode=$mode waited=${t}s" >> "$OUT/meta.txt"
  grep -a -E 'PROBE( |_RX_TOTAL|_TX_END)' "$OUT/rx-$mode.console" "$OUT/tx-$mode.console" >> "$OUT/meta.txt" 2>&1
done
cat "$OUT/meta.txt"
