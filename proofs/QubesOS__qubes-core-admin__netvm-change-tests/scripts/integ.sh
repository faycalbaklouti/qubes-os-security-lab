#!/bin/bash
# usage: integ.sh <tree dir> <label> <test name prefix>...  (qubesd stopped while the tests run)
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/lib.sh
tree=$1; label=$2; shift 2
log=$R/logs/integ-$label.log
if [ -e $R/SKIP-$label ]; then echo "SKIP integ $label: $(cat $R/SKIP-$label)"; exit 3; fi
if [ -e $R/STOP-B ] && [ "$(ps -o args= -p $PPID)" = "bash $R/run-b.sh" ]; then
  echo "STOP before integ $label: another lane is running trials on this host, so part B ends after the stock window $(ts)"
  swaplog "END (part B, stopped before the window $label because another lane is running trials): only the stock window ran; xen 4.19.6-7, stubdom 4.3.4-1 and qubes-core-dom0 4.3.53-1 are the stock packages, qubesd $(systemctl is-active qubesd), test-inst qubes left: $(qvm-ls --raw-list 2>/dev/null | grep -c '^test-inst-'), LOCK released; the remaining windows start only when no other lane is active (boot_id $(boot))"
  kill -TERM $PPID
  exit 3
fi
quietfor "${QUIET_NEED:-1}" "${QUIET_MAX:-15}" || { echo "SKIP integ $label: the host was not quiet for ${QUIET_NEED:-1} minutes in a row within ${QUIET_MAX:-15} minutes"; exit 3; }
susp=$(dmsetup info -c -o name,attr 2>/dev/null | awk 'NR>1 && $2 ~ /s/')
[ -n "$susp" ] && { echo "SKIP integ $label: suspended dm devices: $susp"; exit 3; }
exec 8>/root/e2e/LOCK.display
flock -w 900 8 || { echo "SKIP integ $label: LOCK.display stayed held for 15 minutes"; exit 3; }
say "integration tests $label: tree $(cat $tree/TREE.txt 2>/dev/null), $(rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' ')"
swaplog "NOTE: integration tests $label with qubesd stopped (tree on PYTHONPATH); qubes-guid is started for the test qubes because no qvm-start-daemon runs in the session; holding LOCK and LOCK.display (boot_id $(boot))"
systemctl stop qubesd
setsid bash $R/guid-watch.sh > $R/logs/guid-$label.log 2>&1 < /dev/null 8>&- 9>&- &
gw=$!
cd "$tree"
QUBES_TEST_TEMPLATES=$T PYTHONPATH="$tree" timeout 5400 python3 -m qubes.tests.run -v "$@" > "$log" 2>&1
rc=$?
cd /
kill -- -$gw 2>/dev/null
systemctl start qubesd; waitqubesd
grep -v -E '^please wait|^\.+$|SyntaxWarning|sed .s/' "$log" | cut -c1-300 | head -80
echo "integ $label: runner exit $rc; qubes-guid started: $(grep -c 'qubes-guid started' $R/logs/guid-$label.log)"
left=$(qvm-ls --raw-list 2>/dev/null | grep -c '^test-inst-')
echo "leftover test-inst qubes: $left; suspended dm devices: [$(dmsetup info -c -o name,attr 2>/dev/null | awk 'NR>1 && $2 ~ /s/')]"
swaplog "NOTE: integration tests $label done (runner exit $rc), qubesd running, $left test-inst qubes left (boot_id $(boot))"
flock -u 8
exec 8>&-
