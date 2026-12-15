#!/bin/bash
# usage: run.sh <fn> [args...]   runs one test function detached, appends DONE marker to runs/progress.log
. /root/completion-20261212/EXP-U27/tools/lib.sh
. /root/completion-20261212/EXP-U27/tools/tests.sh
. /root/completion-20261212/EXP-U27/tools/tests2.sh
echo "$(date -u +%FT%TZ) START $*" >> $R/progress.log
"$@" > $R/last-run.out 2>&1
echo "$(date -u +%FT%TZ) DONE $* rc=$?" >> $R/progress.log
