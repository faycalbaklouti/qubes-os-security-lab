#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: one more sequence for the #250 first-commit run, in which "inf" is not preceded
# by "nan" (t250c1.sh showed that a bar that got nan prints nan for every later value): 20.0, inf, 40.0, 100.0.
# Same arms, harness functions and GUI handler check as t250c1.sh.
set -u
source <(sed -n '/^D=\/var\/tmp\/rcal250/,/^echo "== \$(ts) qubes-core-admin-linux#250 first commit/p' /var/tmp/rcal250/t250c1.sh | sed '$d')
echo "== $(ts) extra sequence; boot_id $(cat /proc/sys/kernel/random/boot_id)"
printf '20.0\ninf\n40.0\n100.0\n<EOF>\n' > $D/progress.odd3
echo "######## inf without a nan before it: 20.0, inf, 40.0, 100.0"
setodd progress.odd3
for t in $ARMS; do feed $t odd3; done
for t in calmain cal250c1; do
    echo "-- the updater GUI's stderr handler fed $t's output"
    python3 $D/gui_handler_check.py < $L/$t-odd3.out 2>&1 | grep -v "^ok  <- test-upd-normal" | sed 's/^/     /'
done
setodd progress.normal
echo "== done $(ts)"
