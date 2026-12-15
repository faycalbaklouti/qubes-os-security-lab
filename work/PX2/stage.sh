#!/bin/bash
# assemble the three evidence folders for qubes-os-performance-review (text files only)
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/PX2
S=$L/stage; I=$L/local-in; P=$L/proof/perf2bm; R=$L/rpms
rm -rf $S; mkdir -p $S
mk(){ # dir readme logs... -- scripts... -- bins... -- rpmtags...
  local d=$S/$1; shift; mkdir -p $d/logs $d/scripts $d/bin $d/build
  cp $I/$1 $d/README.md; shift
  while [ "$1" != -- ]; do cp $1 $d/logs/; shift; done; shift
  while [ "$1" != -- ]; do cp $P/$1 $d/scripts/; shift; done; shift
  while [ "$1" != -- ]; do cp $P/bin/$1 $d/bin/; shift; done; shift
  cp $L/build/build.sh $d/build/
  for t in "$@"; do mkdir -p $d/build/$t; cp $R/$t/SOURCE_COMMIT $R/$t/SHA256SUMS $R/$t/build.log $d/build/$t/; done
}
mk impl/maintenance/evidence/bare-metal-rpm-tarwriter README-1007.md \
  $P/logs/e2e-1007.log $P/logs/bench-1007-env.txt $P/logs/bench-1007.jsonl $I/bench-1007-summary.txt -- \
  e2e-1007.sh bench-1007.sh lib.sh -- bench_scan.py -- px2base1007 px2pr1007
mk impl/maintenance/evidence/bare-metal-rpm-qvm-template README-540.md \
  $P/logs/e2e-540.log $P/logs/e2e-540b.log $P/logs/bench-540-env.txt $P/logs/bench-540.jsonl $I/bench-540-summary.txt -- \
  e2e-540.sh e2e-540b.sh bench-540.sh lib.sh -- worker.py -- px2base540 px2pr540 px2base1007
mk impl/vm-startup/evidence/bare-metal-rpm-appmenus README-83.md \
  $P/logs/e2e-83.log $I/e2e-83-timing.txt -- \
  e2e-83.sh lib.sh -- -- px2base83 px2pr83
rmdir $S/impl/vm-startup/evidence/bare-metal-rpm-appmenus/bin
find $S -type f | sort; du -sh $S
