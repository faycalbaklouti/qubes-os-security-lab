#!/bin/bash
# Stop all qrexec-fuzz campaigns at 01:24 UTC, then measure coverage and build the tables.
set -u
target=$(date -u -d '2026-12-13 01:24:00' +%s)
now=$(date -u +%s)
[ "$now" -lt "$target" ] && sleep $((target - now))
echo "stopping campaigns $(date -u +%FT%TZ)"
pkill -INT -f '^/srv/audit/qrexec-fuzz/work/build[^ ]*/h[0-9]_[a-z0-9_]+ -fork=1'
for i in $(seq 1 90); do pgrep -f '^/srv/audit/qrexec-fuzz/work/build[^ ]*/h[0-9]_' > /dev/null || break; sleep 1; done
pgrep -af '^/srv/audit/qrexec-fuzz/work/build[^ ]*/h[0-9]_' | cut -c1-100 && pkill -KILL -f '^/srv/audit/qrexec-fuzz/work/build[^ ]*/h[0-9]_'
for f in /srv/audit/qrexec-fuzz/work/camp/logs/*.log; do echo "# stopped=$(date -u +%FT%TZ) by finish_campaigns.sh (SIGINT)" >> "$f"; done
echo "campaigns stopped $(date -u +%FT%TZ)"
bash /srv/audit/qrexec-fuzz/work/h/coverage.sh > /srv/audit/qrexec-fuzz/work/cov/coverage-run.log 2>&1
python3 /srv/audit/qrexec-fuzz/work/h/tables.py /srv/audit/qrexec-fuzz/work/camp /srv/audit/qrexec-fuzz/work/cov /srv/audit/qrexec-fuzz/work/tables > /srv/audit/qrexec-fuzz/work/tables/tables.log 2>&1
echo "ALL DONE $(date -u +%FT%TZ)"
