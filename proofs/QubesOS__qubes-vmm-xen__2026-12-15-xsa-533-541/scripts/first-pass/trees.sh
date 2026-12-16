#!/bin/bash
set -u
W=./work; T=$W/xentree; X=$W/xen.git; Q=$W/qubes-vmm-xen
rm -rf $T; mkdir -p $T; cd $T; git init -q .
mk_base(){
  git checkout -q --orphan $1; git rm -rfq . >/dev/null 2>&1; git clean -fdqx
  git -C $X archive $2 | tar -x -C $T
  git add -A >/dev/null 2>&1
  git -c user.name=exp -c user.email=exp@invalid commit -q -m "$2 pristine ($(git -C $X rev-parse $2^{commit}))"
  echo "$1 = $2 $(git -C $X rev-parse --short=12 $2^{commit})"
}
apply_q(){
  git checkout -q -f $1; git checkout -q -B $2
  n=0; fail=0
  for p in $(git -C $Q show $3:xen.spec.in | sed -n 's/^Patch[0-9]*:[[:space:]]*//p'); do
    n=$((n+1)); git -C $Q show $3:$p > $W/cur.patch
    if ! patch -p1 -s --fuzz=0 --no-backup-if-mismatch < $W/cur.patch > $W/patch.out 2>&1; then fail=$((fail+1)); echo "FAILED $3 $p"; head -5 $W/patch.out; fi
  done
  git -C $Q show $3:config > xen/.config.qubes
  git add -A >/dev/null 2>&1
  git -c user.name=exp -c user.email=exp@invalid commit -q -m "Qubes $3: $n patches applied, $fail failed"
  echo "$2 ($3 = $(git -C $Q rev-parse --short=12 $3)): $n patches applied, $fail failed; tree $(git rev-parse --short=12 HEAD^{tree})"
}
mk_base base-4.19.6 RELEASE-4.19.6
mk_base base-4.22.0 RELEASE-4.22.0
apply_q base-4.19.6 q-release4.3 origin/release4.3
apply_q base-4.22.0 q-main origin/main
echo DONE-TREES
