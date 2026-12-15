#!/bin/bash
# usage: run2.sh <fn> [args...]   (attempt 2) runs one test function, appends START/DONE to runs/progress.log
. /root/completion-20261212/EXP-U27/tools/lib.sh
. /root/completion-20261212/EXP-U27/tools/tests.sh
. /root/completion-20261212/EXP-U27/tools/tests2.sh
. /root/completion-20261212/EXP-U27/tools/tests3.sh
. /root/completion-20261212/EXP-U27/tools/tests4.sh
. /root/completion-20261212/EXP-U27/tools/tests5.sh
echo "$(date -u +%FT%TZ) START $*" >> $R/progress.log
"$@" > $R/last-run.out 2>&1
echo "$(date -u +%FT%TZ) DONE $* rc=$?" >> $R/progress.log
