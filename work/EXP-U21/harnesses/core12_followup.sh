#!/bin/bash
# Core 12 after H4: F2 "after" measurement, H3 smoke test, H3 campaign.
set -u
while pgrep -f 'qrexec-main/h4_toml' > /dev/null; do sleep 10; done
echo "h4 finished $(date -u +%FT%TZ)"
F=/srv/exp-u21/findings/F2
cd /srv/exp-u21/build/qdb-upstream-fixed
{
  echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) src=$(git -C /srv/exp-u21/wt/qubesdb-fuzzfix-main rev-parse HEAD) variant=fixed"
  timeout 120 taskset -c 12 ./db-daemon_fuzzer -max_total_time=60 -print_final_stats=1 corpus 2>&1 \
    | grep -E 'INITED|DONE|Done|stat::number_of_executed_units|stat::peak_rss|ERROR|SUMMARY|#[0-9] 0x'
} > "$F/upstream-fuzzer-60s-fixed.log" 2>&1
echo "f2 fixed measured $(date -u +%FT%TZ)"
cd /srv/exp-u21/smoke && rm -f crash-* oom-* leak-* timeout-*
ASAN_OPTIONS=detect_leaks=0 timeout 90 taskset -c 12 /srv/exp-u21/build/qrexec-main-h3/h3_agent_ctrl -max_total_time=20 \
  -max_len=70000 -timeout=10 -detect_leaks=0 -malloc_limit_mb=4096 /srv/exp-u21/seeds-clean/h3 > /srv/exp-u21/smoke/h3-smoke.log 2>&1
echo "h3 smoke rc=$? $(ls /srv/exp-u21/smoke | tr '\n' ' ') $(date -u +%FT%TZ)"
ASAN_OPTIONS=detect_leaks=0 bash /srv/exp-u21/h/run_campaign.sh h3-agent-main 12 4200 \
  /srv/exp-u21/build/qrexec-main-h3/h3_agent_ctrl 70000 /srv/exp-u21/seeds-clean/h3 -detect_leaks=0 -malloc_limit_mb=4096
