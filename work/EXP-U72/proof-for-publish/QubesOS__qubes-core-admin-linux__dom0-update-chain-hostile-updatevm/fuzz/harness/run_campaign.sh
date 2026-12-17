#!/bin/bash
set -u
BIN=/fuzz/build-src/fuzz/target/x86_64-unknown-linux-gnu/release
export EXP_U72_KEYDB=/fuzz/keydb EXP_U72_SEEDS=/fuzz/seeds EXP_U72_ACCEPT_DIR=/fuzz/accepted
export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1
DURATION=${DURATION:-10800}
mkdir -p /fuzz/crashes/canon_splice /fuzz/crashes/canon_full /fuzz/crashes/sigpkt /fuzz/logs
echo "campaign start $(date -u +%FT%TZ) duration=${DURATION}s host_boot_id=$(cat /proc/sys/kernel/random/boot_id)" | tee /fuzz/logs/campaign.info
rustc_v=$(/root/.cargo/bin/rustc --version); echo "rustc: $rustc_v" >> /fuzz/logs/campaign.info
rpm -q rpm rpm-libs rpm-sequoia >> /fuzz/logs/campaign.info
run() {
    local target=$1 forks=$2 maxlen=$3
    nice -n 10 "$BIN/$target" -fork="$forks" -ignore_crashes=1 -ignore_timeouts=1 -ignore_ooms=1 \
        -detect_leaks=0 -max_total_time="$DURATION" -max_len="$maxlen" -timeout=10 -rss_limit_mb=2048 \
        -dict=/fuzz/rpm.dict -print_final_stats=1 -artifact_prefix="/fuzz/crashes/$target/" \
        "/fuzz/corpus/$target" > "/fuzz/logs/$target.log" 2>&1
    echo "$target finished rc=$? $(date -u +%FT%TZ)" >> /fuzz/logs/campaign.info
}
run canon_splice 4 16384 &
run canon_full 2 200000 &
run sigpkt 2 4096 &
wait
echo "campaign end $(date -u +%FT%TZ)" >> /fuzz/logs/campaign.info
echo CAMPAIGN_DONE >> /fuzz/logs/campaign.info
