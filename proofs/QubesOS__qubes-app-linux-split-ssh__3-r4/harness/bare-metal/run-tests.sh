#!/bin/bash
# run-tests.sh <template> <fix|tests> <label> [test names]: the repository's integration tests through qubes.tests.run
# (qubesd stopped, LOCK held, the test instance's Admin API socket in /run/e2e-rvss), with the dom0 test package
# built from the given commit installed for the run and removed afterwards (stock dom0 has none).
. /root/e2e/REV-SPLITSSH3-DEMI-20261218/scripts/lib.sh
T=$1; DV=$2; LABEL=$3; shift 3
DP=qubes-split-ssh-dom0-1.1.0-1.$DV.fc41.noarch.rpm
HOSTXML=/var/lib/qubes/qubes.xml
CLASSXML=/var/lib/qubes/qubes-class-test.xml
NAMES=""
if [ $# -eq 0 ]; then NAMES="splitssh.tests/TC_00_Direct_$T"; else for t in "$@"; do NAMES="$NAMES splitssh.tests/TC_00_Direct_$T/$t"; done; fi
OUT=$W/logs/tests-$T-$LABEL.log
exec 9>/root/e2e/LOCK
prog "tests $LABEL: waiting for LOCK"
flock 9
swaplog "START tests ($LABEL): qubes.tests.run with qubesd stopped, test instance Admin API socket in /run/e2e-rvss, template $T ($(cat $W/state.$T)), dom0 test package ${DP%.rpm} (stock: not installed), throwaway net qube $NETQ named only in the test-only $CLASSXML, holding LOCK"
prog "tests $LABEL: START"
{
hdr "tests ($LABEL): template $T, package in the template: $(cat $W/state.$T), dom0 test package $DV"
waitq
names $T; timeout 300 qvm-shutdown --wait $V $C $T 2>/dev/null
[ -e $CLASSXML ] && { echo "ABORT: $CLASSXML exists already"; exit 3; }
qvm-check -q $NETQ 2>/dev/null || qvm-create -C AppVM -t $T -l red --prop provides_network=True --prop netvm= $NETQ
echo "== dom0 test package"
rpm -Uvh --oldpackage --force $W/pkgs/$DP 2>&1 | tail -1
rpm -q qubes-split-ssh-dom0 && rpm -V qubes-split-ssh-dom0 && echo "rpm -V clean"
f=$(rpm -ql qubes-split-ssh-dom0 | grep 'splitssh/tests.py$'); sha256sum "$f"
echo "tests in the package: $(grep -c '    def test_' "$f")"
for i in $(seq 120); do pgrep -f '^/usr/bin/python3 /usr/bin/qvm-(create|clone|remove|start)( |$)' >/dev/null || break; sleep 5; done
# A domain stuck in Xen's dying state ((null), --p--d) still counts as running for libvirt, and loading qubes.xml then fails
# on its missing QubesDB (seen 22:27 UTC: two disposables of another lane); wait for it, and abort rather than run into it.
for i in $(seq 60); do xl list | awk 'NR>1 && $1=="(null)"' | grep -q . || break; sleep 5; done
xl list | awk 'NR>1 && $1=="(null)"' | grep -q . && { echo "ABORT: dying domains: $(xl list | awk 'NR>1 && $1=="(null)" {printf "%s:%s ", $2, $5}')"; exit 3; }
systemctl stop qubesd
echo "host qubes.xml before: $(sha256sum $HOSTXML)"
python3 $W/scripts/class-xml.py $HOSTXML $CLASSXML $NETQ
mkdir -p /run/e2e-rvss
echo "\$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=$T python3 run_tests.py -v$NAMES   (run_tests.py: qubes.tests.run with the Admin API socket in /run/e2e-rvss)"
QUBES_TEST_TEMPLATES=$T timeout 7200 python3 $W/scripts/run_tests.py -v $NAMES
echo "(exit $?)"
rm -f $CLASSXML; rm -rf /run/e2e-rvss
echo "host qubes.xml after:  $(sha256sum $HOSTXML)"
systemctl start qubesd
hdr "tests done"
} > $OUT 2>&1
prog "tests $LABEL: test block rc=$?"
{
hdr "restore"
rm -f $CLASSXML; rm -rf /run/e2e-rvss
# A lane domain the test run left running without its qubesdb-daemon would make qubesd fail at start (seen 22:28 UTC)
for d in $(xl list | awk 'NR>1 && ($1 ~ /^(e2e-rvss|test-inst-)/) {print $1}'); do
  [ -S /var/run/qubes/qubesdb.$d.sock ] || { echo "leftover running domain $d without qubesdb, destroyed"; xl destroy "$d"; }
done
systemctl is-active qubesd >/dev/null || systemctl start qubesd || { echo "qubesd failed to start:"; journalctl -u qubesd -n 3 --no-pager | tail -n 2; }
waitq
for d in $(xl list | awk '$1 ~ /^test-inst-/ {print $1}'); do echo "leftover domain $d"; xl destroy "$d"; done
[ -e /var/lib/qubes/qubes-test.xml ] && { echo "leftover qubes-test.xml removed"; rm -f /var/lib/qubes/qubes-test.xml; }
[ -e /etc/qubes/policy.d/10-test.policy ] && { echo "leftover 10-test.policy removed"; rm -f /etc/qubes/policy.d/10-test.policy; }
for lv in $(lvs --noheadings -o lv_name qubes_dom0 9>&- | awk '$1 ~ /^vm-test-inst-/'); do echo "leftover volume $lv"; lvremove -f "qubes_dom0/$lv" >/dev/null 9>&-; done
rm -rf /var/lib/qubes/appvms/test-inst-*
rpm -q qubes-split-ssh-dom0 >/dev/null 2>&1 && rpm -e qubes-split-ssh-dom0
rpm -q qubes-split-ssh-dom0 && echo "RESTORE FAILED" || echo "dom0 restored: qubes-split-ssh-dom0 not installed (as before)"
echo "host default_netvm: '$(qubes-prefs default_netvm)'"
qvm-ls --raw-list | grep -E '^test-inst' || echo "no test-inst qube left"
} >> $OUT 2>&1
if grep -q "dom0 restored" $OUT && [ ! -e $CLASSXML ] && [ ! -e /run/e2e-rvss ]; then
  swaplog "END tests ($LABEL): qubes-split-ssh-dom0 removed (not installed before), $CLASSXML and /run/e2e-rvss removed, qubesd active, LOCK released"
  prog "tests $LABEL: END restore ok"
else
  swaplog "NOTE tests ($LABEL): restore incomplete, see $OUT; LOCK released"
  prog "tests $LABEL: END restore INCOMPLETE"
fi
