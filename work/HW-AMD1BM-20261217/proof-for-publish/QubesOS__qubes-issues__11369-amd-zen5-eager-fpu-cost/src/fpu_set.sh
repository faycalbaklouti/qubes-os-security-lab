#!/bin/bash
. <lab>/recheck/lib.sh
label=${1:?label}
runs=${2:-5}
arms=${3:-"alone alone512 share share512 wake512"}
meta "$label"
xl vcpu-pin "$A" 0 4
xl vcpu-pin "$B" 0 4
blocks() { grep -o 'blocks=[0-9]*' "$1" | cut -d= -f2; }
for arm in $arms; do
    for i in $(seq "$runs"); do
        o=$L/$label.$arm.$i
        case $arm in
        alone) qvm-run -p "$A" '/home/user/avx_count 10000' > "$o.a" 2>&1
               echo "FPU arm=$arm i=$i a=$(blocks "$o.a")" ;;
        alone512) qvm-run -p "$A" '/home/user/avx512_count 10000' > "$o.a" 2>&1
               echo "FPU arm=$arm i=$i a=$(blocks "$o.a")" ;;
        share) qvm-run -p "$A" '/home/user/avx_count 10000' > "$o.a" 2>&1 &
               qvm-run -p "$B" '/home/user/avx_count 10000' > "$o.b" 2>&1; wait
               echo "FPU arm=$arm i=$i a=$(blocks "$o.a") b=$(blocks "$o.b")" ;;
        share512) qvm-run -p "$A" '/home/user/avx512_count 10000' > "$o.a" 2>&1 &
               qvm-run -p "$B" '/home/user/avx512_count 10000' > "$o.b" 2>&1; wait
               echo "FPU arm=$arm i=$i a=$(blocks "$o.a") b=$(blocks "$o.b")" ;;
        wake512) qvm-run -p "$A" '/home/user/avx512_count 10000' > "$o.a" 2>&1 &
               qvm-run -p "$B" '/home/user/wake_loop 10000 20' > "$o.b" 2>&1; wait
               echo "FPU arm=$arm i=$i a=$(blocks "$o.a") $(grep -o 'wakeups=.*' "$o.b")" ;;
        esac
    done
done | tee "$L/$label.fpu"
xl vcpu-pin "$A" 0 all
xl vcpu-pin "$B" 0 all
