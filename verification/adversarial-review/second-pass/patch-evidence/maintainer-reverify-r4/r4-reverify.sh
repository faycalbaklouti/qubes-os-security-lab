#!/bin/bash
set -u
RR=/srv/qubes-lab/runs/2026-11-30-hostile2; PY=/srv/qubes-lab/.venv/bin/python
W=$RR/scratch/r4v; rm -rf $W; mkdir -p $W; rm -f $RR/evidence/r4-reverify.done
export GIT_COMMITTER_NAME=v GIT_COMMITTER_EMAIL=v@invalid
log() { echo "$*" >> $LOGF; }
wt() { git -C $1 worktree add -q --detach $2 $3; }
fails() { grep -E '^FAILED ' "$1" | sed 's/ - .*//' | sort -u; }
cmpf() { fails $2 > $W/$1.up.f; fails $3 > $W/$1.fx.f
  log "[$1] fixed_by_branch=$(comm -23 $W/$1.up.f $W/$1.fx.f | wc -l) failing_only_on_branch=$(comm -13 $W/$1.up.f $W/$1.fx.f | wc -l) shared=$(comm -12 $W/$1.up.f $W/$1.fx.f | wc -l)"
  comm -13 $W/$1.up.f $W/$1.fx.f | sed 's/^/  ONLY-ON-BRANCH: /' >> $LOGF; }
overlay() { git -C $1 diff --name-only --diff-filter=AM $2 $3 | grep -E "$4" | while read f; do mkdir -p $(dirname $5/$f); git -C $1 show $3:$f > $5/$f; done; }
ca() { LOGF=$W/R-ca.txt; R=/srv/qubes-lab/repos/qubes-core-agent-linux
  log "##### core-agent origin/main $(git -C $R rev-parse --short origin/main) -> $(git -C $R rev-parse --short fix/security-hardening); fw-only $(git -C $R rev-parse --short fix/firewall-leaks-only)"
  wt $R $W/ca-up origin/main; wt $R $W/ca-fx fix/security-hardening; wt $R $W/ca-fw fix/firewall-leaks-only
  overlay $R origin/main fix/security-hardening '^(qubesagent/test_|qubes-rpc/tests/)' $W/ca-up
  log "[core-agent] nmhook changed=$(git -C $R diff --name-only origin/main fix/security-hardening -- network/qubes-nmhook | wc -l) qvm-connect-tcp changed=$(git -C $R diff --name-only origin/main fix/security-hardening -- network/qvm-connect-tcp | wc -l)"
  PYT="qubesagent/test_firewall.py qubesagent/test_firewall_leaks.py qubesagent/test_startapp.py qubesagent/test_vif_route_qubes.py qubesagent/test_rpc_scripts.py qubesagent/test_getimgrgba.py"
  for t in up fx; do (cd $W/ca-$t && PYTHONPATH=$W/ca-$t:$W/ca-$t/test-packages timeout 1200 $PY -m pytest -q -p no:cacheprovider -rf $PYT > $W/ca-$t.py.log 2>&1); log "[core-agent $t python, 6 files] $(tail -n1 $W/ca-$t.py.log)"; done
  cmpf core-agent-py $W/ca-up.py.log $W/ca-fx.py.log
  for t in fx fw; do (cd $W/ca-$t && PYTHONPATH=$W/ca-$t:$W/ca-$t/test-packages timeout 1200 $PY -m pytest -q -p no:cacheprovider -rA qubesagent/test_firewall.py qubesagent/test_firewall_leaks.py > $W/ca-$t.fw.log 2>&1); log "[core-agent $t full test_firewall.py + test_firewall_leaks.py] $(tail -n1 $W/ca-$t.fw.log) | test_006_init: $(grep -E '^(PASSED|FAILED|ERROR) .*test_006_init' $W/ca-$t.fw.log | cut -d' ' -f1 | sort -u | tr '\n' ' ')"; done
  wt /srv/qubes-lab/repos/qubes-linux-utils $W/lu origin/main; make -C $W/lu/qrexec-lib -j8 > $W/lu.build.log 2>&1; log "[linux-utils qrexec-lib build] exit=$?"
  for t in up fx; do d=$W/ca-$t/qubes-rpc/tests
    (cd $d && CPPFLAGS="-I$W/lu/qrexec-lib" LDFLAGS="-L$W/lu/qrexec-lib" timeout 600 make -k test-tar2qfile test-vm-file-editor test-gui-fatal > $W/ca-$t.cbuild.log 2>&1)
    for b in test-tar2qfile test-vm-file-editor test-gui-fatal; do
      if [ -x $d/$b ]; then (cd $d && LD_LIBRARY_PATH=$W/lu/qrexec-lib timeout 300 ./$b > $W/ca-$t.$b.log 2>&1); rc=$?; else rc=BUILD-FAIL; fi
      log "[core-agent $t C $b] rc=$rc PASS=$(grep -c '^PASS' $W/ca-$t.$b.log 2>/dev/null) FAIL=$(grep -c '^FAIL' $W/ca-$t.$b.log 2>/dev/null)"; done; done
  for t in up fx fw; do git -C $R worktree remove --force $W/ca-$t; done; git -C /srv/qubes-lab/repos/qubes-linux-utils worktree remove --force $W/lu; }
gd() { LOGF=$W/R-gd.txt; R=/srv/qubes-lab/repos/qubes-gui-daemon
  log "##### gui-daemon origin/main $(git -C $R rev-parse --short origin/main) -> $(git -C $R rev-parse --short fix/security-hardening)"
  wt $R $W/gd-up origin/main; wt $R $W/gd-fx fix/security-hardening
  overlay $R origin/main fix/security-hardening '/tests/' $W/gd-up
  for t in up fx; do
    for sub in gui-daemon pulse; do (cd $W/gd-$t/$sub/tests && timeout 600 make -k all > $W/gd-$t.$sub.build.log 2>&1); log "[gui-daemon $t build $sub/tests] exit=$? errors=$(grep -c 'error:' $W/gd-$t.$sub.build.log)"; done
    for b in gui-daemon/tests/test-xside gui-daemon/tests/test-double-buffer pulse/tests/test-pacat; do n=$(basename $b)
      if [ -x $W/gd-$t/$b ]; then (cd $(dirname $W/gd-$t/$b) && timeout 300 ./$n > $W/gd-$t.$n.log 2>&1); rc=$?; else rc=BUILD-FAIL; fi
      log "[gui-daemon $t $n] rc=$rc '$(grep -E 'tests failed' $W/gd-$t.$n.log 2>/dev/null | tail -n1)' FAIL-lines=$(grep -c '^FAIL' $W/gd-$t.$n.log 2>/dev/null)"; done
    (cd $W/gd-$t && timeout 300 $PY -m pytest -q -p no:cacheprovider -rf window-icon-updater/tests > $W/gd-$t.py.log 2>&1); log "[gui-daemon $t icon-receiver pytest] $(tail -n1 $W/gd-$t.py.log)"; done
  grep -h -E '^FAIL' $W/gd-up.test-xside.log 2>/dev/null | head -12 | sed 's/^/  up xside: /' >> $LOGF
  wt $R $W/gd-43 v4.3.19; git -C $W/gd-43 am -q $RR/improve/qubes-gui-daemon/qubes-gui-daemon-v4.3.patch > /dev/null 2>&1 && log "[gui-daemon v4.3.19 backport] git am PASS" || log "[gui-daemon v4.3.19 backport] git am FAIL"
  if [ -f $W/gd-43/gui-daemon/tests/Makefile ]; then (cd $W/gd-43/gui-daemon/tests && timeout 600 make -k all > $W/gd-43.build.log 2>&1 && ./test-xside > $W/gd-43.xside.log 2>&1); log "[gui-daemon v4.3.19+backport test-xside] rc=$? '$(grep -E 'tests failed' $W/gd-43.xside.log 2>/dev/null | tail -n1)'"; else log "[gui-daemon v4.3.19+backport] no gui-daemon/tests harness in the backport"; fi
  for t in up fx 43; do git -C $R worktree remove --force $W/gd-$t; done; }
kn() { LOGF=$W/R-kn.txt; R=/srv/qubes-lab/repos/qubes-linux-kernel
  log "##### kernel origin/main $(git -C $R rev-parse --short origin/main) -> $(git -C $R rev-parse --short fix/security-hardening)"
  wt $R $W/k-up origin/main; wt $R $W/k-fx fix/security-hardening
  overlay $R origin/main fix/security-hardening '^tests/' $W/k-up
  for t in up fx; do (cd $W/k-$t && KERNEL_TARBALL=/srv/qubes-lab/builds/linux-src/linux-7.3.5.tar.xz timeout 2400 $PY -m pytest -q -p no:cacheprovider -rf tests > $W/k-$t.log 2>&1); log "[kernel $t tests/] $(tail -n1 $W/k-$t.log)"; done
  cmpf kernel $W/k-up.log $W/k-fx.log; grep -E '^FAILED ' $W/k-up.log | sed 's/ - .*//;s/^/  up failing: /' >> $LOGF
  for t in up fx; do git -C $R worktree remove --force $W/k-$t; done; }
xn() { LOGF=$W/R-xn.txt; R=/srv/qubes-lab/tcb/qubes-vmm-xen-r4.3
  git -C $R fetch -q origin +refs/heads/release4.3:refs/remotes/origin/release4.3
  log "##### xen origin/release4.3 $(git -C $R rev-parse --short origin/release4.3) -> $(git -C $R rev-parse --short fix/xen-tcb-hardening)"
  wt $R $W/x-up origin/release4.3; wt $R $W/x-fx fix/xen-tcb-hardening
  overlay $R origin/release4.3 fix/xen-tcb-hardening '^tests/' $W/x-up
  for t in up fx; do (cd $W/x-$t && XEN_TARBALL=$RR/scratch/k9-fable/xen-apply/xen-4.19.6.tar.gz timeout 2400 $PY -m pytest -q -p no:cacheprovider -rf tests > $W/x-$t.log 2>&1); log "[xen $t tests/ (all spec patches applied at fuzz 0)] $(tail -n1 $W/x-$t.log)"; done
  cmpf xen $W/x-up.log $W/x-fx.log; grep -E '^FAILED ' $W/x-up.log | sed 's/ - .*//;s/^/  up failing: /' >> $LOGF
  log "[xen] dropped changes absent from branch: eager_fpu=$(git -C $R diff origin/release4.3 fix/xen-tcb-hardening | grep -c -E '^\+.*should_use_eager_fpu') ddp=$(git -C $R diff origin/release4.3 fix/xen-tcb-hardening | grep -c -E '^\+.*DDP_CTRL') lakefield_model=$(git -C $R diff origin/release4.3 fix/xen-tcb-hardening | grep -c -E '^\+.*INTEL_FAM6_LAKEFIELD|^\+.*0x8a')"
  for t in up fx; do git -C $R worktree remove --force $W/x-$t; done; }
ca & gd & kn & xn & wait
cat $W/R-ca.txt $W/R-gd.txt $W/R-kn.txt $W/R-xn.txt > $RR/evidence/r4-reverify.log
mkdir -p $RR/evidence/r4v; cp $W/*.log $W/*.f $RR/evidence/r4v/ 2>/dev/null; rm -rf $W
touch $RR/evidence/r4-reverify.done
