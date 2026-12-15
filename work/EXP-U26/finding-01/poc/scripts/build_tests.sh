#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
R=/srv/qubes-lab/runs/completion-20261212
cd $W
if [ ! -d xtf ]; then cp -a $R/XK-e2e/xtf xtf; fi
rm -rf xtf/tests/expu26-pvprobe xtf/tests/expu26-hvmmsr
cp -a staging-xtf/expu26-pvprobe staging-xtf/expu26-hvmmsr xtf/tests/
cd xtf && git log -1 --format='xtf base %h %s' 2>/dev/null
make -j8 TESTS="$(ls -d tests/* | tr '\n' ' ')" > $W/logs/10-xtf-build.log 2>&1; echo "xtf make rc=$?"
grep -E 'error|warning' $W/logs/10-xtf-build.log | head -20
ls -la tests/expu26-pvprobe/test-pv64-expu26-pvprobe tests/expu26-hvmmsr/test-hvm64-expu26-hvmmsr 2>&1
cd $W && mkdir -p bin
gcc -O2 -Wall -Wextra -Werror -static -I $W/src/xen-4.19.6/xen/include -o bin/expu26-settarget staging-tools/expu26-settarget.c > $W/logs/10-settarget-build.log 2>&1; echo "settarget gcc rc=$?"; cat $W/logs/10-settarget-build.log | head
file bin/expu26-settarget
