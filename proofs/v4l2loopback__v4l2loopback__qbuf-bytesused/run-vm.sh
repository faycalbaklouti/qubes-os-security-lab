#!/bin/bash
# Throwaway Ubuntu 24.04 cloud VM for the v4l2loopback test (lane K1b). Serial log: $1
cd "$(dirname "$0")"
exec timeout ${VMTIMEOUT:-3600} qemu-system-x86_64 -name e2e-k1b-v4l -machine q35,accel=kvm -cpu host -smp 4 -m 3072 -nodefaults -display none -no-reboot \
  -drive file=disk.qcow2,if=virtio -drive file=seed.iso,if=virtio,media=cdrom \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22841-:22 -device virtio-net-pci,netdev=n0 \
  -serial "file:$1"
