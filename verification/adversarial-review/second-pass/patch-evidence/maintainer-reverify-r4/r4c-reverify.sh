#!/bin/bash
set -u
RR=/srv/qubes-lab/runs/2026-11-30-hostile2
W=$RR/scratch/r4c; rm -rf $W; mkdir -p $W; rm -f $RR/evidence/r4c-reverify.done; L=$RR/evidence/r4c-reverify.log; : > $L
export GIT_COMMITTER_NAME=v GIT_COMMITTER_EMAIL=v@invalid
log() { echo "$*" >> $L; }
wt() { git -C $1 worktree add -q --detach $2 $3; }
overlay() { git -C $1 diff --name-only --diff-filter=AM $2 $3 | grep -E "$4" | while read f; do mkdir -p $(dirname $5/$f); git -C $1 show $3:$f > $5/$f; done; }
GC=/srv/qubes-lab/repos/qubes-gui-common; VC=/srv/qubes-lab/repos/qubes-core-vchan-xen; LU=/srv/qubes-lab/repos/qubes-linux-utils; QDB=/srv/qubes-lab/repos/qubes-core-qubesdb
wt $LU $W/lu origin/main; make -C $W/lu/qrexec-lib -j8 > $W/lu.build.log 2>&1; (cd $W/lu/qrexec-lib && for f in libqubes-rpc-filecopy.so.* libqubes-pure.so.*; do ln -sf $f $(echo $f | sed 's/\.so\..*/.so/'); done)
PURE=$(dirname $(dirname $(find $W/lu -path '*/qubes/pure.h' | head -1)))
log "##### inputs: gui-common $(git -C $GC rev-parse --short HEAD), vchan-xen $(git -C $VC rev-parse --short HEAD), linux-utils $(git -C $LU rev-parse --short origin/main) (pure.h dir $(echo $PURE | sed "s#$W/##")), qubesdb $(git -C $QDB rev-parse --short origin/main) (headers from origin/main)"
wt $QDB $W/qdb origin/main
X="-I$GC/include -I$VC/vchan -I$PURE -I$W/qdb/include -L$W/lu/qrexec-lib"
export LD_LIBRARY_PATH=$W/lu/qrexec-lib
R=/srv/qubes-lab/repos/qubes-gui-daemon
wt $R $W/gd-up origin/main; wt $R $W/gd-fx fix/security-hardening; wt $R $W/gd-43 v4.3.19
overlay $R origin/main fix/security-hardening '/tests/' $W/gd-up
git -C $W/gd-43 am -q $RR/improve/qubes-gui-daemon/qubes-gui-daemon-v4.3.patch >/dev/null 2>&1 && log "[gui-daemon v4.3.19] backport git am PASS" || log "[gui-daemon v4.3.19] backport git am FAIL"
for t in up fx 43; do
  for sub in gui-daemon pulse; do [ -f $W/gd-$t/$sub/tests/Makefile ] || { log "[gui-daemon $t] no $sub/tests"; continue; }
    (cd $W/gd-$t/$sub/tests && timeout 600 make -k all EXTRA_CFLAGS="$X" > $W/gd-$t.$sub.build.log 2>&1); log "[gui-daemon $t build $sub/tests] exit=$? errors=$(grep -c 'error:' $W/gd-$t.$sub.build.log) warnings=$(grep -c 'warning:' $W/gd-$t.$sub.build.log)"; done
  for b in gui-daemon/tests/test-xside gui-daemon/tests/test-double-buffer pulse/tests/test-pacat; do n=$(basename $b)
    [ -f $W/gd-$t/$(dirname $b)/Makefile ] || continue
    if [ -x $W/gd-$t/$b ]; then (cd $(dirname $W/gd-$t/$b) && timeout 300 ./$n > $W/gd-$t.$n.log 2>&1); rc=$?; else rc=BUILD-FAIL; fi
    log "[gui-daemon $t $n] rc=$rc '$(grep -E 'tests? failed' $W/gd-$t.$n.log 2>/dev/null | tail -n1)' PASS=$(grep -c '^PASS' $W/gd-$t.$n.log 2>/dev/null) FAIL=$(grep -c '^FAIL' $W/gd-$t.$n.log 2>/dev/null)"; done
  [ -d $W/gd-$t/window-icon-updater/tests ] && { (cd $W/gd-$t && PYTHONPATH=$LU/imgconverter timeout 300 /usr/bin/python3 -m pytest -q -p no:cacheprovider -rf window-icon-updater/tests > $W/gd-$t.py.log 2>&1); log "[gui-daemon $t icon-receiver pytest (system python3)] $(tail -n1 $W/gd-$t.py.log)"; }
done
for t in up 43; do grep -h -E '^FAIL' $W/gd-$t.test-xside.log $W/gd-$t.test-pacat.log 2>/dev/null | cut -c1-160 | sed "s/^/  $t FAIL: /" >> $L; done
grep -h -E '^FAILED' $W/gd-up.py.log 2>/dev/null | cut -c1-160 | sed 's/^/  up pytest: /' >> $L
for t in up fx 43; do grep -h -E 'error:' $W/gd-$t.gui-daemon.build.log $W/gd-$t.pulse.build.log 2>/dev/null | sort -u | head -3 | cut -c1-200 | sed "s/^/  $t build error: /" >> $L; done
for t in up fx 43; do git -C $R worktree remove --force $W/gd-$t; done; git -C $LU worktree remove --force $W/lu; git -C $QDB worktree remove --force $W/qdb
mkdir -p $RR/evidence/r4c; cp $W/*.log $RR/evidence/r4c/ 2>/dev/null; rm -rf $W; touch $RR/evidence/r4c-reverify.done
