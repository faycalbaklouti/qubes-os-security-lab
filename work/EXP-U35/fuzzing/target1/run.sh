#!/bin/bash
# EXP-U35: run one libFuzzer campaign in fork mode.
# usage: run.sh <project> <tag> <seconds> <forks> [ENV=VAL ...]
set -u
. /srv/lanes/EXP-U35/env.sh
proj=$1; tag=$2; secs=$3; forks=$4; shift 4
for kv in "$@"; do export "$kv"; done
bin=/srv/lanes/EXP-U35/fz/$proj/fuzz/target/x86_64-unknown-linux-gnu/release/fuzz_device
out=/srv/lanes/EXP-U35/fz/runs/$tag
mkdir -p $out/corpus $out/artifacts
cp -n /srv/lanes/EXP-U35/fz/seeds/* $out/corpus/ 2>/dev/null
{
echo "WORKING: EXP-U35 - fuzz $tag"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) start=$(date -u +%FT%TZ)"
echo "project=$proj env=$* forks=$forks max_total_time=$secs binary_sha256=$(sha256sum $bin | cut -c1-16)"
} > $out/meta.txt
cd $out
ASAN_OPTIONS=detect_leaks=0:abort_on_error=1 nice -n 5 $bin corpus -fork=$forks -ignore_crashes=1 -ignore_timeouts=1 -ignore_ooms=1 \
  -timeout=5 -rss_limit_mb=1024 -max_len=4096 -dict=/srv/lanes/EXP-U35/fz/virtgpu.dict -detect_leaks=0 \
  -artifact_prefix=$out/artifacts/ -max_total_time=$secs -print_final_stats=1 > $out/fuzz.log 2>&1
echo "end=$(date -u +%FT%TZ) rc=$?" >> $out/meta.txt
echo FUZZ_DONE_$tag
