#!/bin/bash
J=/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U23-ver/build
rm -f $J/BUILDS_DONE
{ echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
  $J/build-rpm.sh f01-orig f01orig; echo "f01orig rc=$?"
  $J/build-rpm.sh f01-spec f01spec; echo "f01spec rc=$?"
  echo "end=$(date -u +%FT%TZ)"; } > $J/run-both.log 2>&1
touch $J/BUILDS_DONE
