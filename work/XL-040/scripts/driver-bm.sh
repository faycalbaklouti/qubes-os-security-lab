#!/bin/bash
set -euo pipefail
mkdir -p /srv/lanes/XL-040/tmp/logs

for h in perf2bm amd1bm; do
  echo "=== $h (3 runs) ==="
  ssh -o BatchMode=yes "$h" 'rm -rf /tmp/xl040-bm && mkdir -p /tmp/xl040-bm'
  scp -q /srv/lanes/XL-040/tmp/xtf-bin.tar.gz /srv/lanes/XL-040/tmp/run-bm.sh "$h:/tmp/xl040-bm/"
  ssh -o BatchMode=yes "$h" 'tar -C /tmp/xl040-bm -xzf /tmp/xl040-bm/xtf-bin.tar.gz'
  for i in 1 2 3; do
    ssh -o BatchMode=yes "$h" 'bash /tmp/xl040-bm/run-bm.sh' > "/srv/lanes/XL-040/tmp/logs/${h}-r43-run${i}.log" 2>&1
    echo "$h run$i exit=$?"
  done
  ssh -o BatchMode=yes "$h" 'rm -rf /tmp/xl040-bm'
done

ls -lh /srv/lanes/XL-040/tmp/logs/
