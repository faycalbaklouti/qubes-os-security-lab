#!/bin/bash
# Non-xen feature sets, virtio-queue and Miri, with a scratch `use std::os::fd::RawFd;` in
# vm-memory/src/mmap/mod.rs because os-handle doesn't compile without the xen feature.
set -u
V=$WORK
export RUSTUP_HOME=$V/rust/rustup CARGO_HOME=$V/rust/cargo PATH=$V/rust/cargo/bin:$PATH CARGO_BUILD_JOBS=4
ref=$1; log=$2; tag=$(echo "$ref" | tr '/' '_')
R=$WORK/repo
W=$V/wt-nonxen-$tag
export CARGO_TARGET_DIR=$V/target-nonxen-$tag
git -C $R worktree remove --force $W 2>/dev/null
git -C $R worktree add -f --detach $W "$ref" >/dev/null 2>&1
cd $W
sed -i '0,/^use std::io;/s//use std::io;\nuse std::os::fd::RawFd;/' vm-memory/src/mmap/mod.rs
{
echo "ref $ref = $(git rev-parse HEAD) + scratch RawFd import:"; git diff
for f in "" "--features backend-mmap,backend-bitmap" "--features backend-mmap,backend-atomic,iommu"; do
  echo "=== \$ cargo test -p vm-memory $f"; (cd vm-memory && nice -n 10 cargo test $f 2>&1 | grep -E '^test result|FAILED|panicked|^error')
done
echo "=== \$ cargo test -p virtio-queue"; nice -n 10 cargo test -p virtio-queue 2>&1 | grep -E '^test result|FAILED|panicked|^error'
echo "=== \$ cargo +nightly miri test --features backend-mmap,backend-bitmap (vm-memory)"
(cd vm-memory && MIRIFLAGS='-Zmiri-disable-isolation -Zmiri-backtrace=full' nice -n 10 cargo +nightly miri test --features backend-mmap,backend-bitmap 2>&1 | grep -E '^test result|FAILED|Undefined|^error')
} > "$log" 2>&1
cd /; git -C $R worktree remove --force $W
echo DONE >> "$log"
