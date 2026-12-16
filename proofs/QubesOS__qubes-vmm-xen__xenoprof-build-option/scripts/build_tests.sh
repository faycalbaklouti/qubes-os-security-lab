#!/bin/bash
set -u
W=/srv/build/xen-audit
R=/srv/qubes-lab/runs/completion-20261212
cd $W
if [ ! -d xtf ]; then cp -a $R/XK-e2e/xtf xtf; fi
rm -rf xtf/tests/pvprobe xtf/tests/hvmmsr
cp -a staging-xtf/pvprobe staging-xtf/hvmmsr xtf/tests/
cd xtf && git log -1 --format='xtf base %h %s' 2>/dev/null
make -j8 TESTS="$(ls -d tests/* | tr '\n' ' ')" > $W/logs/10-xtf-build.log 2>&1; echo "xtf make rc=$?"
grep -E 'error|warning' $W/logs/10-xtf-build.log | head -20
ls -la tests/pvprobe/test-pv64-pvprobe tests/hvmmsr/test-hvm64-hvmmsr 2>&1
cd $W && mkdir -p bin
gcc -O2 -Wall -Wextra -Werror -static -I $W/src/xen-4.19.6/xen/include -o bin/settarget staging-tools/settarget.c > $W/logs/10-settarget-build.log 2>&1; echo "settarget gcc rc=$?"; cat $W/logs/10-settarget-build.log | head
file bin/settarget
