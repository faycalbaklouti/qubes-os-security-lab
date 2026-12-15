#!/bin/bash
# Re-run of the mirage-net-xen ring harness: stock, with shared-memory-ring PR #46 (real diff), and with the proposed fix.
set -u
L=/srv/qubes-lab/runs/completion-20261212/EXP-U8-sub
cd $L
sed -i '8d' f01_setup.py
python3 f01_setup.py > f01_setup.out 2>&1 || { echo SETUP_FAILED; tail -20 f01_setup.out; exit 1; }
W=$L/work/f01_build
{
echo "# host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
echo "# ocaml: $(ocaml -version) dune: $(dune --version)"
for d in mirage-net-xen shared-memory-ring; do echo "# $d: $(git -C /srv/qubes-lab/runs/EXP-U8/src/$d log -1 --format='%H %s')"; done
echo
echo '## A. stock mirage-net-xen 2.1.9 + stock shared-memory-ring 3.2.1'
echo '$ dune exec harness/test_f01.exe'
(cd $W && dune exec harness/test_f01.exe 2>&1; echo "EXIT_CODE=$?")
echo
echo '## B. stock mirage-net-xen 2.1.9 + shared-memory-ring with PR #46 (7b0bbbc) applied'
(cd $W/shared-memory-ring && patch -p1 < $L/pr46.diff)
echo '$ dune exec harness/test_f01.exe'
(cd $W && dune exec harness/test_f01.exe 2>&1; echo "EXIT_CODE=$?")
echo
echo '## C. proposed fix (shared-memory-ring + mirage-net-xen patches, not PR #46)'
(cd $W/shared-memory-ring && git checkout -q -- . && git status --porcelain && patch -p1 < $L/EXP-U8-01-shared-memory-ring.patch)
(cd $W/mirage-net-xen && patch -p1 < $L/EXP-U8-01-mirage-net-xen.patch)
echo '$ dune exec harness/test_f01.exe'
(cd $W && dune exec harness/test_f01.exe 2>&1; echo "EXIT_CODE=$?")
echo '$ dune runtest shared-memory-ring'
(cd $W && dune runtest shared-memory-ring 2>&1 | tail -15; echo "EXIT_CODE=${PIPESTATUS[0]}")
} > $L/f01-rerun.log 2>&1
cp $W/harness/test_f01.ml $L/test_f01.ml
echo DONE
