#!/bin/bash
cd /work/proof
: > logs/fuzz-real-debsign-fix-big.log
for seed in 21 22 23; do
  python3 fuzz_real_debsign.py /work/repo 6000 $seed >> logs/fuzz-real-debsign-fix-big.log 2>&1
  echo "seed=$seed rc=$?" >> logs/fuzz-real-debsign-fix-big.log
done
echo BIGFUZZDONE >> logs/fuzz-real-debsign-fix-big.log
