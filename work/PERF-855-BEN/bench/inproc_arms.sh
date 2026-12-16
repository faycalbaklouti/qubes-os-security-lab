
cd /root/e2e/PERF-855-BEN
for pass in 1 2; do
 for arm in main ben-rebased 4933032b; do
  PYTHONPATH=/root/e2e/PERF-855-BEN/src-$arm python3 bench.py --label inproc-$arm-pass$pass --out results --attach-device e2e-p855-back:loop5 --only micro > logs/inproc-$arm-pass$pass.log 2>&1
  echo "== $arm pass $pass exit=$?"; grep -E "block available|pci available|Qubes\(\) load" logs/inproc-$arm-pass$pass.log | cut -c1-260
 done
done
