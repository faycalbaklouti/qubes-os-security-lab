#!/bin/bash
# EXP-U35: build one fuzz project. usage: build.sh <name> [asan-virgl]
set -u
. /srv/lanes/EXP-U35/env.sh
name=$1
cd /srv/lanes/EXP-U35/fz/$name/fuzz
echo "WORKING: EXP-U35 - fuzz build $name $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
# Pin the exact versions the server's own Cargo.lock uses.
[ -f Cargo.lock ] || cargo +nightly generate-lockfile 2>&1 | tail -1
for p in rutabaga_gfx@0.1.85 magma-gpu@0.1.85 vm-memory@0.18.0 vhost@0.17.0 vhost-user-backend@0.23.0 virtio-queue@0.18.0 virtio-bindings@0.2.7 vmm-sys-util@0.15.0; do
  n=${p%@*}; v=${p#*@}
  cargo +nightly update -p $n --precise $v 2>&1 | grep -v '^ *Updating crates.io' | tail -1
done
cargo +nightly tree -p vgh-fuzz-$name --depth 2 2>/dev/null | grep -E 'rutabaga_gfx|magma-gpu|vm-memory|vhost|virtio-queue|virtio-bindings|vmm-sys-util|qubes-virtgpu-host' | sort -u
time nice -n 5 cargo +nightly fuzz build fuzz_device 2>&1 | tail -15
ls -la target/x86_64-unknown-linux-gnu/release/fuzz_device && echo BUILD_OK_$name
