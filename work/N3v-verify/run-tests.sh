#!/bin/bash
# Usage: run-tests.sh [--release] [test filter...]
# Builds fakexen.so and runs the harness tests against the unmodified crate.
set -eu
export PATH=$HOME/.cargo/bin:$PATH
here=$(cd "$(dirname "$0")" && pwd)
repo=${REPO:-$here/repo}
profile=()
if [ "${1:-}" = "--release" ]; then profile=(--release); shift; fi
gcc -O2 -Wall -Wextra -Werror -shared -fPIC -o "$here/fakexen.so" "$here/harness/fakexen.c" -ldl -lpthread
dir=$(mktemp -d "$here/fakexen-run.XXXXXX")
export FAKEXEN_DIR=$dir
export CARGO_TARGET_DIR=$here/target
export CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_RUNNER="env LD_PRELOAD=$here/fakexen.so"
cd "$repo"
rc=0
cargo test "${profile[@]}" -- --test-threads=1 --nocapture "$@" || rc=$?
cp "$dir/ioctl.log" "$here/logs/last-shim-ioctl.log" 2>/dev/null || true
rm -rf "$dir"
exit $rc
