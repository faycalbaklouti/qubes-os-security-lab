#!/bin/bash
set -u
S=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-linux-kernel/scratch; I=$(dirname $S); L=$I/logs; R=/srv/qubes-lab/repos/qubes-linux-kernel; TARBALL=$S/wt-main/linux-7.3.5.tar; BR=fix/security-hardening-v2
run() { # name dir args...
  local name=$1 dir=$2; shift 2
  { echo "# $name"; echo "# tree: $(git -C $dir log -1 --format='%h %s' HEAD) (+ worktree changes: $(git -C $dir status --short | wc -l) files)"; echo "# command: python3 -m pytest -v -p no:cacheprovider $*";
    cd $dir && python3 -m pytest -v -p no:cacheprovider --basetemp=$S/pytest-tmp/$name "$@" 2>&1; echo "# exit status: $?"; } > $L/$name.log
  printf '%-40s %s\n' $name "$(grep -E '^=+ .*(passed|failed|error|no tests ran)' $L/$name.log | tail -1)"
}
fresh() { # dir commit
  git -C $R worktree remove --force $1 2>/dev/null; rm -rf $1
  git -C $R worktree add -q --detach $1 $2; ln -sf $TARBALL $1/linux-7.3.5.tar
}
# 1. old series tip 39ce628 (its 6-hunk patch), tested with the final test file and harnesses
fresh $S/ev-old 39ce628
git -C $S/ev-old checkout -q $BR -- tests/test_xen_backends_hardening.py tests/harness
run old-series-39ce628-with-final-tests $S/ev-old tests/test_xen_backends_hardening.py
# 2. netback fixed with xenvif_fatal_tx_err() instead (scratch-only variant patch)
fresh $S/ev-var $BR
cp $S/variant/0001-scratch-only-ctrl-ring-overflow-handled-with-xenvif_.patch $S/ev-var/
sed -i 's|^Patch65: .*|Patch65: 0001-scratch-only-ctrl-ring-overflow-handled-with-xenvif_.patch|' $S/ev-var/kernel.spec.in
run netback-variant-xenvif_fatal_tx_err $S/ev-var tests/test_xen_backends_hardening.py -k netback
# 3. full suite on the final branch and on origin/main
fresh $S/ev-final $BR
run final-branch-all-tests $S/ev-final tests
fresh $S/ev-main origin/main
run origin-main-existing-tests $S/ev-main tests
ls $S/ev-main/tests 2>&1 | head -2
for d in ev-old ev-var ev-final ev-main; do git -C $R worktree remove --force $S/$d; done
