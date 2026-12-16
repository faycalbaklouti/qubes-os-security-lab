#!/bin/bash
# CI command set from vm-memory's .buildkite files, run on one checkout ref.
# usage: ci.sh <ref> <logfile>
set -u
V=$WORK
export RUSTUP_HOME=$V/rust/rustup CARGO_HOME=$V/rust/cargo PATH=$V/rust/cargo/bin:$PATH CARGO_BUILD_JOBS=4
ref=$1; log=$2
W=$V/wt-$(echo "$ref" | tr '/' '_')
git -C $WORK/repo worktree remove --force "$W" 2>/dev/null
git -C $WORK/repo worktree add -f --detach "$W" "$ref" >/dev/null 2>&1
export CARGO_TARGET_DIR=$V/target-ci-$(echo "$ref" | tr '/' '_')
cd "$W" || exit 1
run() { echo "=== \$ $*"; nice -n 10 bash -c "$*" 2>&1 | tail -n "${TAILN:-15}"; echo "=== exit ${PIPESTATUS[0]}"; }
{
echo "ref $ref = $(git rev-parse HEAD)  rustc: $(rustc --version)"
run cargo fmt --all -- --check
run 'cd vm-memory && RUSTFLAGS="-D warnings" cargo build --release --all-targets --all-features'
for f in "" "--all-features" "--features xen,backend-bitmap" "--features backend-mmap,backend-bitmap" "--features backend-mmap,backend-atomic,iommu"; do
  TAILN=6 run "cd vm-memory && cargo test $f 2>&1 | grep -E '^test result|FAILED|panicked|^error'"
done
TAILN=6 run "cargo test -p virtio-queue 2>&1 | grep -E '^test result|FAILED|panicked|^error'"
TAILN=400 run "cd vm-memory && cargo clippy --all-targets --all-features -- -D warnings -D clippy::undocumented_unsafe_blocks 2>&1 | grep -E '^ *--> |^(error|warning)' "
run 'cd vm-memory && RUSTDOCFLAGS="-D warnings" RUSTFLAGS="--cfg RUSTDOC_disable_feature_compat_errors" cargo doc --all-features --no-deps'
run 'cd vm-memory && RUSTFLAGS="-D warnings" cargo check --target x86_64-pc-windows-gnu --no-default-features --features backend-bitmap,backend-mmap,backend-atomic,iommu'
run "cd vm-memory && MIRIFLAGS='-Zmiri-disable-isolation -Zmiri-backtrace=full' cargo +nightly miri test --features backend-mmap,backend-bitmap 2>&1 | grep -E '^test result|FAILED|Undefined|^error'"
} > "$log" 2>&1
git -C $WORK/repo worktree remove --force "$W"
echo DONE >> "$log"
