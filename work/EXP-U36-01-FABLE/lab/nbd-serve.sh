#!/bin/sh
set -eu
D=/srv/e2e/u36f/nbd
mkdir -p "$D"
if [ -f "$D/qemu-nbd.pid" ] && kill -0 "$(cat "$D/qemu-nbd.pid")" 2>/dev/null; then
  echo "already running pid $(cat "$D/qemu-nbd.pid")"; exit 0
fi
if ss -ltn | grep -q ':10836 '; then echo "port 10836 busy"; exit 5; fi
qemu-nbd --read-only --persistent --shared=8 --format=qcow2 --bind=<private-ip> --port=10836 \
  --fork --pid-file="$D/qemu-nbd.pid" /srv/e2e/base/base-r44dev-20261214.qcow2
sleep 1
echo "started pid $(cat "$D/qemu-nbd.pid") host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
