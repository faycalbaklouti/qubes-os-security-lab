#!/usr/bin/env bash
cd /srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE/build
echo "WORKING: EXP-U33-F01-FABLE - driver builds $(date -u +%FT%TZ)" > run_build.log
setsid nohup bash -c 'bash /srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE/build/run_build.sh all >> /srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE/build/run_build.log 2>&1; echo "RUN_BUILD_EXIT=$? $(date -u +%FT%TZ)" >> /srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE/build/run_build.log' > /dev/null 2>&1 < /dev/null &
echo started pid $!
