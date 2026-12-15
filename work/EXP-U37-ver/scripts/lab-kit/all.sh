#!/bin/bash
K=/root/completion-20261212/EXP-U37-ver
P=$K/logs/ALL.progress
mkdir -p "$K/logs"
step() {
  echo "START $* $(date -u +%FT%TZ)" >> "$P"
  bash "$K/run.sh" "$@"
  echo "END $* rc=$? $(date -u +%FT%TZ)" >> "$P"
}
step setup
step f03 before
step f03 patched
step f03 reverted
qvm-shutdown --wait --timeout 300 sd-gpg
step f01 before work
step f01 before sys-net
step f01 patched work
step f01 reverted work
step f01 alt-global-default-dvm work
step f02 sd-log
echo "ALL_DONE $(date -u +%FT%TZ)" >> "$P"
