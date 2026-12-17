#!/bin/bash
# XEN-CPU-SIDECHAN-EVAL-20261217-ver: boot the signed Qubes R4.3 xen-hypervisor-4.19.6-9 binary under KVM with the
# R4.3.2 installer kernel as dom0, once per case, and keep Xen's serial log. Only Xen's boot-time decisions are read.
set -u
D=/srv/e2e/xcsver/bootmatrix
XEN=/srv/e2e/xcsver/xen-4.19.6-9/xen
K=/srv/e2e/xcsver/vm/x/vmlinuz
I=/srv/e2e/xcsver/vm/x/initrd.img
STOCK="dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off"
INTEL="host,+vmx,+invtsc"
ZEN2="host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc"
FAM18="host,family=18,model=1,stepping=0,+vmx,+invtsc"
mkdir -p "$D"
run_case() {
  local name=$1 cpu=$2 extra=$3 log="$D/$1.log"
  rm -f "$log" "$D/$name.pid"
  echo "case=$name cpu=$cpu extra=[$extra] host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) date=$(date -u +%FT%TZ)" > "$D/$name.meta"
  qemu-system-x86_64 -name "xcsver-bm-$name" -machine q35,accel=kvm,mem-merge=off -cpu "$cpu" -smp 2 -m 3072 \
    -kernel "$XEN" -append "console=com1 com1=115200,8n1 $STOCK $extra" -initrd "$K console=hvc0,$I" \
    -net none -serial file:"$log" -display none -no-reboot -pidfile "$D/$name.pid" -daemonize
  local t=0
  until grep -q -E 'Scheduling granularity|Panic on CPU|Domain 0 crashed' "$log" 2>/dev/null || [ $t -ge 240 ]; do sleep 2; t=$((t+2)); done
  sleep 3
  kill "$(cat "$D/$name.pid")" 2>/dev/null
  echo "case=$name waited=${t}s lines=$(wc -l < "$log")" >> "$D/$name.meta"
}
run_case c1-intel-stock "$INTEL" "" &
run_case c2-zen2-stock "$ZEN2" "" &
run_case c3-zen2-ibpb-ctxt-switch "$ZEN2" "spec-ctrl=ibpb-ctxt-switch=1" &
wait
run_case c4-zen2-ibpb1 "$ZEN2" "spec-ctrl=ibpb=1" &
run_case c5-zen2-ibpb-entry-dom0 "$ZEN2" "spec-ctrl=ibpb-entry=dom0,bhb-entry=dom0" &
run_case c6-zen2-eager-fpu1 "$ZEN2" "spec-ctrl=eager-fpu=1" &
wait
run_case c7-intel-bhb-seq-long "$INTEL" "spec-ctrl=bhb-seq=long" &
run_case c8-zen2-ibpb-entry "$ZEN2" "spec-ctrl=ibpb-entry" &
run_case c9-intel-fam18-stock "$FAM18" "" &
wait
echo DONE
