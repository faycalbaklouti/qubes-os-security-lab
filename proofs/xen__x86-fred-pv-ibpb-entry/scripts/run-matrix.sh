#!/bin/sh
# Emulator runs on an emulated FRED CPU (Bochs wildcat_lake), one run per line
# of the matrix below.  Each run directory gets its bochsrc (paths relative to
# the run directory), serial.log, msrcount.log and meta.txt.
set -u
W=${WORK:-$(cd "$(dirname "$0")/.." && pwd)}
A=$W/arms
RUNS=$W/runs
BASE="loglvl=all guest_loglvl=all noreboot console_timestamps=boot console=com1 com1=115200,8n1 bootscrub=0 dom0_mem=64M dom0_max_vcpus=1 sync_console iommu=0 watchdog=0"
mkdir -p "$RUNS"

# run_one <name> <xen-arm> <xtf-test[:argument]> <fred:0|1> [extra cmdline]
run_one() {
  name=$1 arm=$2 test=$3 fred=$4
  shift 4
  extra="$*"
  xtfarg=
  case $test in
    *:*) xtfarg=${test#*:}; test=${test%%:*} ;;
  esac
  R=$RUNS/$name
  rm -rf "$R"
  mkdir -p "$R/iso/boot/grub"
  cp "$A/xen-$arm.gz" "$R/iso/boot/xen.gz"
  cp "$A/test-pv64-$test" "$R/iso/boot/test"
  cmdline="$BASE fred=$fred${extra:+ $extra}"
  cat >"$R/iso/boot/grub/grub.cfg" <<EOF
set timeout=0
set default=0
menuentry "xen" {
  multiboot2 /boot/xen.gz $cmdline
  module2 /boot/test${xtfarg:+ $xtfarg}
}
EOF
  grub-mkrescue -o "$R/boot.iso" "$R/iso" >"$R/mkrescue.log" 2>&1 || { echo "MKISO-FAILED $name"; return 1; }
  cat >"$R/bochsrc" <<EOF
megs: 512
cpu: model=wildcat_lake, count=1, ips=100000000, reset_on_triple_fault=0
romimage: file=../../bochs-inst/share/bochs/BIOS-bochs-latest, options=fastboot
vgaromimage: file=../../bochs-inst/share/bochs/VGABIOS-lgpl-latest.bin
pci: enabled=1, chipset=i440fx
ata0-master: type=cdrom, path=boot.iso, status=inserted
boot: cdrom
com1: enabled=1, mode=file, dev=serial.log
display_library: nogui
log: bochs.log
panic: action=fatal
error: action=report
info: action=report
debug: action=ignore
clock: sync=none, time0=1
EOF
  {
    echo "run $name"
    echo "xen_arm xen-$arm.gz sha256 $(sha256sum "$A/xen-$arm.gz" | cut -d' ' -f1)"
    echo "xtf_test test-pv64-$test${xtfarg:+ argument $xtfarg} sha256 $(sha256sum "$A/test-pv64-$test" | cut -d' ' -f1)"
    echo "cmdline $cmdline"
    echo "bochs $(git -C "$W/bochs-src" log -1 --format=%H) model wildcat_lake, with the MSR write counter"
    echo "start $(date -u +%FT%TZ)"
  } >"$R/meta.txt"
  echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)" >"$R/host.txt"
  (cd "$R" && MSRCOUNT_LOG="$R/msrcount.log" nice -n 10 "$W/bochs-inst/bin/bochs" -q -f bochsrc >bochs.out 2>&1) &
  pid=$!
  t=0
  while kill -0 $pid 2>/dev/null && [ $t -lt 400 ]; do
    if grep -q -a -E 'Test result:|Panic on CPU|Assertion .* failed|Reboot in|Dom0 crashed' "$R/serial.log" 2>/dev/null; then
      sleep 3
      break
    fi
    sleep 2
    t=$((t + 2))
  done
  kill $pid 2>/dev/null || true
  sleep 1
  kill -9 $pid 2>/dev/null || true
  wait $pid 2>/dev/null
  echo "end $(date -u +%FT%TZ) after ${t}s" >>"$R/meta.txt"
  rm -rf "$R/iso" "$R/boot.iso"
  echo "RUN-DONE $name ${t}s $(grep -a -m1 -o 'Test result: [A-Z]*' "$R/serial.log" 2>/dev/null || grep -a -m1 -o -E 'Assertion .* failed|Panic on CPU [0-9]+' "$R/serial.log" 2>/dev/null || echo no-result)"
}

matrix() {
  cat <<'EOF'
sysenter-if-staging-stock-fred1 stg-stock-rel pv-sysenter-if 1
sysenter-if-staging-stock-fred0 stg-stock-rel pv-sysenter-if 0
sysenter-if-staging-fix-fred1 stg-fix-rel pv-sysenter-if 1
sysenter-if-staging-fix-fred0 stg-fix-rel pv-sysenter-if 0
sysenter-if-staging-reverted-fred1 stg-revert-rel pv-sysenter-if 1
sysenter-if-4.22.0-stock-fred1 r4220-stock-rel pv-sysenter-if 1
sysenter-cr0-staging-debug-stock-fred1 stg-stock-dbg pv-sysenter-cr0 1
sysenter-cr0-staging-debug-stock-fred0 stg-stock-dbg pv-sysenter-cr0 0
sysenter-cr0-staging-debug-fix-fred1 stg-fix-dbg pv-sysenter-cr0 1
sysenter-cr0-staging-debug-reverted-fred1 stg-revert-dbg pv-sysenter-cr0 1
sysenter-cr0-staging-stock-fred1 stg-stock-rel pv-sysenter-cr0 1
regression-staging-fix-fred1-example stg-fix-rel example 1
regression-staging-fix-fred1-selftest stg-fix-rel selftest 1
regression-staging-fix-fred1-pv-iopl-hypercall stg-fix-rel pv-iopl:hypercall 1
regression-staging-fix-fred1-pv-iopl-vmassist stg-fix-rel pv-iopl:vmassist 1
regression-staging-fix-fred1-xsa-339 stg-fix-rel xsa-339 1
regression-staging-fix-fred0-example stg-fix-rel example 0
regression-staging-fix-fred0-selftest stg-fix-rel selftest 0
regression-staging-fix-fred0-pv-iopl-hypercall stg-fix-rel pv-iopl:hypercall 0
regression-staging-fix-fred0-pv-iopl-vmassist stg-fix-rel pv-iopl:vmassist 0
regression-staging-fix-fred0-xsa-339 stg-fix-rel xsa-339 0
regression-staging-debug-fix-fred1-pv-iopl-hypercall stg-fix-dbg pv-iopl:hypercall 1
regression-staging-debug-fix-fred1-pv-iopl-vmassist stg-fix-dbg pv-iopl:vmassist 1
regression-staging-debug-fix-fred1-xsa-339 stg-fix-dbg xsa-339 1
regression-staging-stock-fred1-example stg-stock-rel example 1
regression-staging-stock-fred1-selftest stg-stock-rel selftest 1
regression-staging-stock-fred1-pv-iopl-hypercall stg-stock-rel pv-iopl:hypercall 1
regression-staging-stock-fred1-pv-iopl-vmassist stg-stock-rel pv-iopl:vmassist 1
regression-staging-stock-fred1-xsa-339 stg-stock-rel xsa-339 1
spec-entry-staging-fred0-default stg-stock-rel pv-spec-entry-count 0
spec-entry-staging-fred1-default stg-stock-rel pv-spec-entry-count 1
spec-entry-staging-fred0-ibpb-entry stg-stock-rel pv-spec-entry-count 0 spec-ctrl=ibpb-entry
spec-entry-staging-fred1-ibpb-entry stg-stock-rel pv-spec-entry-count 1 spec-ctrl=ibpb-entry
spec-entry-4.22.0-fred1-ibpb-entry r4220-stock-rel pv-spec-entry-count 1 spec-ctrl=ibpb-entry
spec-entry-staging-fred1-ibpb-entry-ibpb stg-stock-rel pv-spec-entry-count 1 spec-ctrl=ibpb-entry,ibpb
EOF
}

echo "MATRIX-START $(date -u +%FT%TZ)${ONLY:+ only $ONLY}"
matrix | grep -E "${ONLY:-.}" | {
  n=0
  while read -r line; do
    # shellcheck disable=SC2086
    run_one $line &
    n=$((n + 1))
    if [ $((n % 6)) -eq 0 ]; then
      wait
    fi
  done
  wait
}
echo "BOCHS-MATRIX-DONE $(date -u +%FT%TZ)"
