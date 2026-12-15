#!/bin/bash
# Stop all EXP-U21 campaigns at 01:24 UTC, then measure coverage and build the tables.
set -u
target=$(date -u -d '2026-12-13 01:24:00' +%s)
now=$(date -u +%s)
[ "$now" -lt "$target" ] && sleep $((target - now))
echo "stopping campaigns $(date -u +%FT%TZ)"
pkill -INT -f '^/srv/exp-u21/build[^ ]*/h[0-9]_[a-z0-9_]+ -fork=1'
for i in $(seq 1 90); do pgrep -f '^/srv/exp-u21/build[^ ]*/h[0-9]_' > /dev/null || break; sleep 1; done
pgrep -af '^/srv/exp-u21/build[^ ]*/h[0-9]_' | cut -c1-100 && pkill -KILL -f '^/srv/exp-u21/build[^ ]*/h[0-9]_'
for f in /srv/exp-u21/camp/logs/*.log; do echo "# stopped=$(date -u +%FT%TZ) by finish_campaigns.sh (SIGINT)" >> "$f"; done
echo "campaigns stopped $(date -u +%FT%TZ)"
bash /srv/exp-u21/h/coverage.sh > /srv/exp-u21/cov/coverage-run.log 2>&1
python3 /srv/exp-u21/h/tables.py /srv/exp-u21/camp /srv/exp-u21/cov /srv/exp-u21/tables > /srv/exp-u21/tables/tables.log 2>&1
echo "ALL DONE $(date -u +%FT%TZ)"
