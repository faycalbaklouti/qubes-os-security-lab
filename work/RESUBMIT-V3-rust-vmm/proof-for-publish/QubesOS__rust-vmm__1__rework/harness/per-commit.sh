#!/bin/bash
# Each commit of the branch on its own: vm-memory tests with all features, and the xen tests.
set -u
V=$WORK
export RUSTUP_HOME=$V/rust/rustup CARGO_HOME=$V/rust/cargo PATH=$V/rust/cargo/bin:$PATH CARGO_BUILD_JOBS=4
export CARGO_TARGET_DIR=$V/target-percommit
R=$WORK/repo
W=$V/wt-percommit
git -C $R worktree remove --force $W 2>/dev/null
git -C $R worktree add -f --detach $W origin/os-handle >/dev/null 2>&1
cd $W
for c in $(git -C $R rev-list --reverse origin/os-handle..fix/vm-memory-lazy-xen-grant-safety); do
  git checkout -q $c
  echo "=== $(git log --oneline -1)"
  for f in "--all-features" "--features xen,backend-bitmap"; do
    echo "--- cargo test -p vm-memory $f"
    (cd vm-memory && nice -n 10 cargo test $f 2>&1 | grep -E '^test result|FAILED|panicked|^error')
  done
done
cd /; git -C $R worktree remove --force $W
echo DONE
