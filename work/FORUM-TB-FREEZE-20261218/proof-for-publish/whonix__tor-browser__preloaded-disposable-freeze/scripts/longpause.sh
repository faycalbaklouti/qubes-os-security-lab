#!/bin/bash
# usage: longpause.sh LABEL DVM N WAIT_S [extra runner args]
# N preloads pause together, wait WAIT_S without the display lock, then N launches.
set -u
cd "$(dirname "$0")/.."
LABEL=$1; DVM=$2; N=$3; WAIT=$4; shift 4
qvm-features "$DVM" preload-dispvm-max "$N"
for i in $(seq 900); do
  ready=0
  for d in $(qvm-features "$DVM" preload-dispvm); do
    [ -n "$(qvm-features "$d" preload-dispvm-completed 2>/dev/null)" ] && \
      [ "$(qvm-ls --raw-data --fields state "$d")" = Paused ] && ready=$((ready + 1))
  done
  [ "$ready" -ge "$N" ] && break
  sleep 2
done
echo "$LABEL preloads paused: $ready at $(date -u +%T), waiting ${WAIT}s" | tee -a logs/all.out
sleep "$WAIT"
bash scripts/batch.sh "$LABEL" preload "$N" 0 --dvm "$DVM" --preload-max "$N" "$@"
keep=$(grep "^$LABEL KEEPING_FROZEN " logs/all.out | tail -1 | cut -d' ' -f3)
for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' -v t="$DVM" '$2=="DispVM" && $3==t {print $1}'); do
  [ "$d" = "$keep" ] || qvm-kill "$d" >/dev/null 2>&1
done
qvm-features "$DVM" preload-dispvm-max 0
