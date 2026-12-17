#!/bin/sh
set -u
BASE=/srv/qubes-lab/runs/completion-20261212/EXP-U71
W=$BASE/bochs-work
B=$W/inst/share/bochs
RUNS=$BASE/bochs-runs

run_one() {
  rname=$1
  R="$RUNS/$rname"
  rm -rf "$R" && mkdir -p "$R"
  cat >"$R/bochsrc" <<EOF
megs: 512
cpu: model=wildcat_lake, count=1, ips=100000000, reset_on_triple_fault=0
romimage: file=$B/BIOS-bochs-latest, options=fastboot
vgaromimage: file=$B/VGABIOS-lgpl-latest.bin
pci: enabled=1, chipset=i440fx
ata0-master: type=cdrom, path=$W/isos/$rname.iso, status=inserted
boot: cdrom
com1: enabled=1, mode=file, dev=$R/serial.log
display_library: nogui
log: $R/bochs.log
panic: action=fatal
error: action=report
info: action=report
debug: action=ignore
clock: sync=none, time0=1
EOF
  {
    echo "run $rname"
    echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
    echo "bochs $(git -C "$W/Bochs" log -1 --format=%H) model wildcat_lake"
    echo "iso_sha256 $(sha256sum "$W/isos/$rname.iso" | cut -d' ' -f1)"
    echo "start $(date -u +%FT%TZ)"
  } >"$R/meta.txt"
  (cd "$R" && nice -n 10 "$W/inst/bin/bochs" -q -f bochsrc >bochs.out 2>&1) &
  pid=$!
  t=0
  while kill -0 $pid 2>/dev/null && [ $t -lt 120 ]; do
    if grep -q -E 'Test result:|Panic on CPU|halting machine|Reboot in|Dom0 crashed' "$R/serial.log" 2>/dev/null; then
      sleep 3
      break
    fi
    sleep 2
    t=$((t + 2))
  done
  kill $pid 2>/dev/null || true
  sleep 1
  kill -9 $pid 2>/dev/null || true
  echo "end $(date -u +%FT%TZ) after ${t}s" >>"$R/meta.txt"
  echo "=== RUN $rname (${t}s) ==="
  grep -E 'Using (FRED|IDT)|Test result:|Control \(#UD\)|Phase [12]|Fail:|Panic|Assertion|Support for PV guests:|Xen settings:|XPTI|Hardware hints:|Hardware features:' "$R/serial.log" 2>/dev/null || echo "(no matching lines)"
}

for r in rel422-sysenter-fred1 rel422-sysenter-fred0 dbg422-sysenter-fred1 stg-sysenter-fred1; do
  run_one "$r" &
done
wait
for r in stg-sysenter-fred0 rel422-spec-fred1 rel422-spec-fred0 stg-spec-fred1; do
  run_one "$r" &
done
wait
echo "BOCHS-MATRIX-DONE"
