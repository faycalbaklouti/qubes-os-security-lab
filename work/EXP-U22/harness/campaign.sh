#!/bin/bash
# EXP-U22 host side (aws4): start fuzz workers pinned to cores 26-31.
# usage: . campaign.sh <out-dir-name> <seconds> <slice-seconds>   (sets DEADLINE unless already set)
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
OUT=$W/$1; SECS=$2; SLICE=$3
mkdir -p $OUT/logs $OUT/crashes
: ${DEADLINE:=$(( $(date +%s) + SECS ))}
echo "campaign $(date -u +%FT%TZ) deadline_epoch=$DEADLINE secs=$SECS boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)" | tee -a $OUT/logs/campaign.txt
# run <script> <id> <tag> <variant...>      extra container environment: RUN_ENV="-e A=b"
run() {
  local script=$1 id=$2 tag=$3; shift 3
  taskset -c 26-31 podman run -d --rm --name u22-w$id --memory 10g --device /dev/zero:/dev/xen/gntdev $RUN_ENV \
    -v $W/harness:/work/harness:ro -v $W/build:/work/build:ro -v $W/seeds:/work/seeds:ro -v $OUT:/out \
    -v $W/seeds-agent:/work/seeds-agent:ro -v $W/seeds-agent-big:/work/seeds-agent-big:ro -v $W/seeds-agent-r43:/work/seeds-agent-r43:ro \
    localhost/u22-fuzz:f41b bash /work/harness/$script $id $tag $DEADLINE $SLICE "$@" >> $OUT/logs/campaign.txt 2>&1
  echo "$(date -u +%FT%TZ) started w$id $script tag=$tag variants=$* env=$RUN_ENV" >> $OUT/logs/campaign.txt
}
