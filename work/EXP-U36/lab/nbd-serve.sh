#!/bin/sh
# EXP-U36: read-only NBD export of the R4.4 development base image, for the lane's lab on aws3
# (aws4 was at its lab limit; the base image exists only here and aws3 has no room for a 29 GB copy).
set -eu
D=/srv/e2e/u36nbd
mkdir -p "$D"
if [ -f "$D/qemu-nbd.pid" ] && kill -0 "$(cat "$D/qemu-nbd.pid")" 2>/dev/null; then
  echo "already running pid $(cat "$D/qemu-nbd.pid")"; exit 0
fi
qemu-nbd --read-only --persistent --shared=8 --format=qcow2 --bind=<private-ip> --port=10836 \
  --fork --pid-file="$D/qemu-nbd.pid" /srv/e2e/base/base-r44dev-20261214.qcow2
sleep 1
echo "started pid $(cat "$D/qemu-nbd.pid")"
