#!/bin/bash
# Runs inside a throwaway localhost/sgl-bins-build:f44 container.
# /work is the lane scratch (tmp/); CARGO_HOME and CARGO_TARGET_DIR point into a podman volume.
set -u
echo "host=$(cat /etc/hostname 2>/dev/null) container_boot_id=$(cat /proc/sys/kernel/random/boot_id) utc=$(date -u +%FT%TZ)"
dnf -q -y install virglrenderer-devel >/dev/null 2>&1 || { echo "dnf install virglrenderer-devel failed"; exit 1; }
echo "virglrenderer $(pkg-config --modversion virglrenderer)"
rustc --version
cargo --version

cd /work/src/qubes-virtgpu-host || exit 1
echo "=== cargo build --locked --release --features xen --bins --examples"
cargo build --locked --release --features xen --bins --examples 2>&1 | tail -n 3
echo "build_exit=${PIPESTATUS[0]}"
grep -A2 -E 'name = "(rutabaga_gfx|vm-memory|vhost-user-backend)"' Cargo.lock | grep -E 'name|source|version'

gcc -O2 -Wall -Wextra -shared -fPIC -o /work/harness/gntshim.so /work/harness/orig/gntshim.c -ldl || exit 1

BIN=$CARGO_TARGET_DIR/release/examples/xen_ring_lifetime
for mode in plain unref detach reattach ctxdetach-unref; do
  for reuse in "" 1; do
    echo
    echo "=== RUN mode=$mode reuse=${reuse:-0}"
    if [ -n "$reuse" ]; then
      env LD_PRELOAD=/work/harness/gntshim.so FAKE_GUESTMEM=/tmp/guestmem HARNESS_MODE=$mode HARNESS_REUSE=1 GNTSHIM_LOG_MUNMAP=1 "$BIN" 2>&1 | grep -v 'munmap va=.* len=[0-9]\{5,\}'
    else
      env LD_PRELOAD=/work/harness/gntshim.so FAKE_GUESTMEM=/tmp/guestmem HARNESS_MODE=$mode "$BIN" 2>&1
    fi
    echo "exit=${PIPESTATUS[0]}"
  done
done

echo
echo "=== fd layout and fd limit of the real server binary (lead 1), soft limit set to 1024 first"
SRV=$CARGO_TARGET_DIR/release/qubes-virtgpu-host
rm -f /tmp/gpu.sock
( ulimit -n 1024; exec "$SRV" -c cross-domain -s /tmp/gpu.sock ) >/tmp/srv.log 2>&1 &
pid=$!
for _ in $(seq 1 100); do [ -S /tmp/gpu.sock ] && break; sleep 0.1; done
if [ -S /tmp/gpu.sock ]; then
  echo "server pid=$pid listening"
  grep 'Max open files' /proc/$pid/limits
  for f in /proc/$pid/fd/*; do printf '%s -> %s\n' "${f##*/}" "$(readlink "$f")"; done | sort -n
  ls /proc/$pid/task | wc -l | sed 's/^/threads=/'
else
  echo "server did not create its socket"; cat /tmp/srv.log
fi
kill $pid 2>/dev/null; wait $pid 2>/dev/null
echo "done"
