#!/bin/bash
set -u
RR=/srv/qubes-lab/runs/2026-11-30-hostile2; L=/srv/qubes-lab/repos; R=$L/qubes-gui-daemon
W=$RR/scratch/r4d; rm -rf $W; mkdir -p $W; rm -f $RR/evidence/r4d-reverify.done; OUT=$RR/evidence/r4d-reverify.log; : > $OUT
export GIT_COMMITTER_NAME=v GIT_COMMITTER_EMAIL=v@invalid PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=$L/qubes-core-admin:$L/qubes-linux-utils/imgconverter:$L/qubes-core-admin-client
GD="-I$L/qubes-gui-common/include -I$L/qubes-core-vchan-xen/vchan -I/srv/qubes-lab/build/gd-inc"; PA="-I$L/qubes-core-vchan-xen/vchan -I$L/qubes-core-qubesdb/include"
suite() { # worktree logfile -> prints "fail_lines build_fail notbuilt pytest_rc"
  local wt=$1 lg=$2 f=0 nb=0 bf=0 prc=na
  : > $lg
  for spec in "gui-daemon/tests|$GD" "pulse/tests|$PA"; do d=$wt/$(echo "$spec" | cut -d'|' -f1); x=$(echo "$spec" | cut -d'|' -f2)
    [ -f $d/Makefile ] || continue; make -s -C $d clean >/dev/null 2>&1
    make -k -C $d EXTRA_CFLAGS="$x" all >> $lg 2>&1 || bf=$((bf+1))
    for t in $d/test-*.c; do t=$(echo $t | sed 's/\.c$//'); [ -x $t ] || { nb=$((nb+1)); continue; }; (cd $d && timeout 300 ./$(basename $t)) >> $lg 2>&1; done
    make -s -C $d clean >/dev/null 2>&1; done
  if [ -d $wt/window-icon-updater/tests ]; then (cd $wt && timeout 300 python3 -m pytest -q -p no:cacheprovider window-icon-updater/tests >> $lg 2>&1); prc=$?; fi
  f=$(grep -c -E '^FAIL' $lg); p=$(grep -c -E '^PASS' $lg); echo "PASS=$p FAIL=$f build_fail=$bf not_built=$nb pytest_rc=$prc"; }
git -C $R worktree add -q --detach $W/wt origin/main
n=0; for C in $(git -C $R rev-list --reverse origin/main..fix/security-hardening); do n=$((n+1))
  prod=$(git -C $R diff --name-only $C^ $C | grep -v -E '/tests/' | tr '\n' ' ')
  git -C $W/wt checkout -q -f --detach $C && git -C $W/wt clean -qfdx
  a=$(suite $W/wt $W/c$n-after.log)
  if [ -n "$prod" ]; then git -C $W/wt checkout -q $C^ -- $prod; b=$(suite $W/wt $W/c$n-before.log); else b="(test-only commit)"; fi
  git -C $W/wt checkout -q -f --detach $C && git -C $W/wt clean -qfdx
  echo "[$n $(git -C $R rev-parse --short $C) $(git -C $R log -1 --format=%s $C | cut -c1-60)] AFTER: $a | BEFORE (prod from parent: $prod): $b" >> $OUT
done
git -C $W/wt checkout -q -f --detach fix/security-hardening && git -C $W/wt clean -qfdx
echo "[tip $(git -C $R rev-parse --short fix/security-hardening)] whole suite: $(suite $W/wt $W/tip.log)" >> $OUT
git -C $R worktree remove --force $W/wt
git -C $R worktree add -q --detach $W/v43 v4.3.19; git -C $W/v43 am -q $RR/improve/qubes-gui-daemon/qubes-gui-daemon-v4.3.patch >/dev/null 2>&1 && am=PASS || am=FAIL
echo "[v4.3.19 + backport] git am $am; suite: $(suite $W/v43 $W/v43.log)" >> $OUT
B=$(git -C $W/v43 rev-list --count v4.3.19..HEAD); for i in $(seq 1 $B); do C=$(git -C $W/v43 rev-list --reverse v4.3.19..HEAD | sed -n "$i p"); prod=$(git -C $W/v43 diff --name-only $C^ $C | grep -v -E '/tests/' | tr '\n' ' ')
  git -C $W/v43 checkout -q -f --detach $C; a=$(suite $W/v43 $W/v43-c$i-after.log); [ -n "$prod" ] && { git -C $W/v43 checkout -q $C^ -- $prod; b=$(suite $W/v43 $W/v43-c$i-before.log); } || b="(test-only)"
  echo "[v4.3 backport commit $i $(git -C $W/v43 log -1 --format=%s $C | cut -c1-60)] AFTER: $a | BEFORE: $b" >> $OUT; done
git -C $R worktree remove --force $W/v43
grep -h -E '^FAIL' $W/c*-before.log | sort | uniq -c | sort -rn | head -40 | cut -c1-170 | sed 's/^/  before FAIL: /' >> $OUT
mkdir -p $RR/evidence/r4d; cp $W/*.log $RR/evidence/r4d/; rm -rf $W; touch $RR/evidence/r4d-reverify.done
