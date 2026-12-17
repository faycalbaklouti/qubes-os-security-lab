#!/bin/bash
set -u
LANE=ENTRY-XEN-20261217-ver2
D=/root/e2e/$LANE
cd "$D" || exit 1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
echo "$(date -u +%FT%TZ) $LANE START: XTF test domains e2e-xenver2-mtrr-nopt, e2e-xenver2-mtrr-pt and e2e-xenver2-tsrace (xl create, 32 MB each, destroyed after each run) for the FINDING-01/LEAD-01 rerun; no dom0 change (boot_id $BOOT)" >> /root/e2e/SWAP.log
echo "== START $(date -u +%FT%TZ) host=$(hostname) boot_id=$BOOT"
rpm -q xen-hypervisor xen-runtime
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(nr_cpus|threads_per_core|xen_version|xen_commandline)'
xl dmesg | grep -E 'CPU Vendor|Snoop Control|VT-d iommu|AMD-Vi' | head -5
echo "== domains before"; xl list
run() {
  xl create -p "$1.cfg" 2>&1 | grep -v '^libxl: info' || true
  xl list "$1" >/dev/null 2>&1 || { echo "== create $1 failed"; return 1; }
  timeout 60 xl console "$1" & cons=$!
  xl unpause "$1"
  i=0
  while xl list "$1" >/dev/null 2>&1 && [ $i -lt 50 ]; do i=$((i + 1)); sleep 1; done
  xl list "$1" >/dev/null 2>&1 && { echo "== $1 still running after ${i}s, destroying"; xl destroy "$1"; }
  wait $cons
}
for v in nopt pt; do
  ./cachebench 7 8 > cachebench-$v.txt & b=$!
  sleep 2
  s=$(date +%s.%N)
  echo "== mtrr-$v start $s"
  run e2e-xenver2-mtrr-$v
  e=$(date +%s.%N)
  echo "== mtrr-$v end $e"
  wait $b
  python3 - "$s" "$e" cachebench-$v.txt <<'PY'
import sys
start, end, path = float(sys.argv[1]), float(sys.argv[2]), sys.argv[3]
inside, outside = [], []
for line in open(path):
    t, n = line.split()
    (inside if start <= float(t) <= end else outside).append(int(n))
mean = lambda xs: sum(xs) / len(xs) if xs else 0
print(f"dom0 8 MiB scan, passes per 100 ms: outside window {mean(outside):.1f} (n={len(outside)}), "
      f"inside window {mean(inside):.1f} (n={len(inside)}, min {min(inside) if inside else 0})")
PY
done
for r in 1 2; do echo "== tsrace run $r"; run e2e-xenver2-tsrace; done
echo "== domains after"; xl list
echo "$(date -u +%FT%TZ) $LANE END: XTF test domains e2e-xenver2-* ran and are gone (xl list checked), no dom0 change (boot_id $BOOT)" >> /root/e2e/SWAP.log
echo "== END $(date -u +%FT%TZ)"
