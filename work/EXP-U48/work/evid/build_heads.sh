#!/usr/bin/env bash
# EXP-U48: build the stock Heads ROM for the QEMU TPM 2.0 board at the current master, in the CI-pinned container.
set -euo pipefail
W=/srv/qubes-lab/runs/completion-20261212/EXP-U48
IMG="docker.io/tlaurion/heads-dev-env@sha256:96f8f91c6464305c4a990d59f9ef93910c16c7fd0501a46b43b34a4600a368de"
mkdir -p "$W"
cd "$W"
echo "=== EXP-U48 Heads build start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
if [ ! -d heads/.git ]; then
  git clone --quiet https://github.com/linuxboot/heads.git heads
fi
cd heads
git fetch --quiet origin
git checkout --quiet ca3541e7732ad35e13051deec83ab9b9541d0553
git describe --tags --always
git rev-parse HEAD
nice -n 19 podman run --rm \
  -v "$PWD:$PWD:Z" \
  -w "$PWD" \
  "$IMG" \
  bash -c "source /devenv.sh && make BOARD=qemu-coreboot-fbwhiptail-tpm2 CPUS=16 LOADAVG=24"
echo "=== EXP-U48 Heads build end $(date -u +%FT%TZ)"
ls -l build/x86/qemu-coreboot-fbwhiptail-tpm2/*.rom
sha256sum build/x86/qemu-coreboot-fbwhiptail-tpm2/*.rom
cat build/x86/qemu-coreboot-fbwhiptail-tpm2/hashes.txt || true
echo BUILD_DONE_OK
