#!/bin/sh
# usage: run-unit.sh <label> [unittest args...]
label=$1; shift
cd "$(dirname "$0")"
podman run --rm -v "$PWD:/w:Z" -w /w/qubes-core-admin qca-f41 \
  sh -c 'cat /proc/sys/kernel/random/boot_id; python3 --version; PYTHONPATH=test-packages:/w/qubes-core-qrexec python3 -m unittest -v "$@"' sh "$@" \
  > "logs/$label.log" 2>&1
echo "exit=$?" >> "logs/$label.log"
tail -40 "logs/$label.log"
