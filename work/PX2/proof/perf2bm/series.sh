#!/bin/bash
# waits for the two benchmarks, then runs the three e2e scripts one by one, each under flock /root/e2e/LOCK
cd /root/e2e/PX2
st(){ echo "[$(date -u +%T)] $*" >> logs/series.status; }
st "waiting for benchmarks"
while ! grep -q DONE logs/bench-540-env.txt 2>/dev/null; do sleep 30; done
for s in 83 1007 540; do
  for q in e2e-px2-a e2e-px2-dvm; do qvm-check -q --running $q 2>/dev/null && qvm-shutdown --wait $q; done
  st "waiting for LOCK: e2e-$s"
  flock /root/e2e/LOCK bash e2e-$s.sh > logs/e2e-$s.log 2>&1
  st "done e2e-$s rc=$?"
done
st "ALL DONE"
