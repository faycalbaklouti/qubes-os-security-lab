#!/bin/bash
# usage: sweep.sh PREFIX MODE DVM RUNS "runner args, {} = value" VALUE...
set -u
cd "$(dirname "$0")/.."
PREFIX=$1; MODE=$2; DVM=$3; RUNS=$4; ARGS=$5; shift 5
for v in "$@"; do
  bash scripts/batch.sh "$PREFIX-$v" "$MODE" "$RUNS" 0 --dvm "$DVM" ${ARGS//\{\}/$v}
done
echo "$PREFIX SWEEPDONE" | tee -a logs/all.out
