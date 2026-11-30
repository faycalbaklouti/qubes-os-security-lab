#!/bin/bash
set -u
RR=/srv/qubes-lab/runs/2026-11-30-hostile2; PY=/srv/qubes-lab/.venv/bin/python
W=$RR/scratch/r4b; rm -rf $W; mkdir -p $W; rm -f $RR/evidence/r4b-reverify.done; L=$RR/evidence/r4b-reverify.log; : > $L
export GIT_COMMITTER_NAME=v GIT_COMMITTER_EMAIL=v@invalid
log() { echo "$*" >> $L; }
wt() { git -C $1 worktree add -q --detach $2 $3; }
overlay() { git -C $1 diff --name-only --diff-filter=AM $2 $3 | grep -E "$4" | while read f; do mkdir -p $(dirname $5/$f); git -C $1 show $3:$f > $5/$f; done; }
GC=/srv/qubes-lab/repos/qubes-gui-common; VC=/srv/qubes-lab/repos/qubes-core-vchan-xen; LU=/srv/qubes-lab/repos/qubes-linux-utils
log "##### inputs: qubes-gui-common $(git -C $GC rev-parse --short HEAD), qubes-core-vchan-xen $(git -C $VC rev-parse --short HEAD), qubes-linux-utils origin/main $(git -C $LU rev-parse --short origin/main)"
X="-I$GC/include -I$VC/vchan"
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
  [ -d $W/gd-$t/window-icon-updater/tests ] && { (cd $W/gd-$t && PYTHONPATH=$LU/imgconverter timeout 300 $PY -m pytest -q -p no:cacheprovider -rf window-icon-updater/tests > $W/gd-$t.py.log 2>&1); log "[gui-daemon $t icon-receiver pytest] $(tail -n1 $W/gd-$t.py.log)"; }
done
grep -h -E '^FAIL' $W/gd-up.test-xside.log $W/gd-up.test-double-buffer.log $W/gd-up.test-pacat.log 2>/dev/null | cut -c1-150 | sed 's/^/  up FAIL: /' >> $L
grep -h -E '^FAIL' $W/gd-43.test-xside.log 2>/dev/null | cut -c1-150 | sed 's/^/  v4.3 FAIL: /' >> $L
for t in up fx 43; do git -C $R worktree remove --force $W/gd-$t; done
R=/srv/qubes-lab/repos/qubes-core-agent-linux
wt $LU $W/lu origin/main; make -C $W/lu/qrexec-lib -j8 > $W/lu.build.log 2>&1; log "[linux-utils qrexec-lib build] exit=$?"
(cd $W/lu/qrexec-lib && for f in libqubes-rpc-filecopy.so.* libqubes-pure.so.*; do ln -sf $f $(echo $f | sed 's/\.so\..*/.so/'); done; echo "libs: $(ls *.so* | tr '\n' ' ')" >> $L)
wt $R $W/ca-up origin/main; wt $R $W/ca-fx fix/security-hardening
overlay $R origin/main fix/security-hardening '^qubes-rpc/tests/' $W/ca-up
for t in up fx; do d=$W/ca-$t/qubes-rpc/tests
  (cd $d && CPPFLAGS="-I$W/lu/qrexec-lib" LDFLAGS="-L$W/lu/qrexec-lib" timeout 600 make test-vm-file-editor > $W/ca-$t.vfe.build.log 2>&1)
  if [ -x $d/test-vm-file-editor ]; then (cd $d && LD_LIBRARY_PATH=$W/lu/qrexec-lib timeout 300 ./test-vm-file-editor > $W/ca-$t.vfe.log 2>&1); rc=$?; else rc=BUILD-FAIL; fi
  log "[core-agent $t C test-vm-file-editor] rc=$rc PASS=$(grep -c '^PASS' $W/ca-$t.vfe.log 2>/dev/null) FAIL=$(grep -c '^FAIL' $W/ca-$t.vfe.log 2>/dev/null) $(grep -m1 -o -E 'LeakSanitizer|ERROR: [A-Za-z]+Sanitizer' $W/ca-$t.vfe.log 2>/dev/null)"; done
grep -h -E '^FAIL' $W/ca-up.vfe.log 2>/dev/null | cut -c1-150 | sed 's/^/  up FAIL: /' >> $L
for t in up fx; do git -C $R worktree remove --force $W/ca-$t; done; git -C $LU worktree remove --force $W/lu
mkdir -p $RR/evidence/r4b; cp $W/*.log $RR/evidence/r4b/ 2>/dev/null; rm -rf $W; touch $RR/evidence/r4b-reverify.done
