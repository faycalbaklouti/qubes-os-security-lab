#!/bin/bash
set -u
echo "container_boot_id=$(cat /proc/sys/kernel/random/boot_id) utc=$(date -u +%FT%TZ)"
dnf -q -y install virglrenderer-devel >/dev/null 2>&1 || { echo "dnf install failed"; exit 1; }
cd /work/src/qubes-virtgpu-host || exit 1
cargo build --locked --release --features xen --examples 2>&1 | tail -n 1
BIN=$CARGO_TARGET_DIR/release/examples/xen_ring_lifetime
echo "=== libvirglrenderer symbols that change resource limits (lead 1):"
nm -D --defined-only /usr/lib64/libvirglrenderer.so.1 | grep -i rlimit || echo "none defined"
nm -D --undefined-only /usr/lib64/libvirglrenderer.so.1 | grep -i rlimit || echo "none imported"
for n in 1 16 256; do
  echo
  echo "=== RUN mode=osh-$n under RLIMIT_AS 1.5 GiB"
  ( ulimit -v 1572864; exec env LD_PRELOAD=/work/harness/gntshim.so FAKE_GUESTMEM=/tmp/guestmem HARNESS_MODE=osh-$n "$BIN" ) 2>&1 | grep -v '^\[gntshim\] open'
  echo "exit=${PIPESTATUS[0]}"
done
