#!/bin/bash
# run-cw-err.sh <base|pr>: error path of the post-QWT stage. The post/ folder in the resources qube is renamed for
# the run, so the script's "qvm-copy-to-vm <qube> post" step fails (non-zero exit -> the script's ERR trap exits).
# Records which temporary qubes.Filecopy policy files are left in /etc/qubes/policy.d; restores post/ afterwards.
V=$1; D=/root/e2e/L7/l7b-102; Q=/root/e2e/L7/qw; W=e2e-l7-c102e$V; LOG=$D/cw-err-$V.log; R=e2e-l7-winmgmt
{
echo "=== qvm-create-windows-qube $V error path ($(sha256sum $D/l7b-qcwq.$V | cut -c1-64)) $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "--- before: $(ls /etc/qubes/policy.d | grep -c qvm-create-windows-qube) qvm-create-windows-qube policy files in /etc/qubes/policy.d"
echo "--- in $R: mv ~/qvm-create-windows-qube/post ~/qvm-create-windows-qube/post.l7b-off (makes the copy step fail)"
} > $LOG
$Q qvm-run -q --pass-io $R 'mv ~/qvm-create-windows-qube/post ~/qvm-create-windows-qube/post.l7b-off && ls ~/qvm-create-windows-qube' >> $LOG 2>&1
echo "--- dom0 (as user)$ RESOURCES_QUBE=$R qvm-create-windows-qube -o -y -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml $W" >> $LOG
cd /tmp
runuser -u user -- env RESOURCES_QUBE=$R bash /tmp/l7b-cw/l7b-qcwq.$V -o -y -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml $W < /dev/null >> $LOG 2>&1
rc=$?
sleep 3
{
echo "--- script exit code: $rc"
echo "--- after: qvm-create-windows-qube policy files in /etc/qubes/policy.d:"
ls -la /etc/qubes/policy.d/ | grep qvm-create-windows-qube || echo "    none"
for f in /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy; do [ -f "$f" ] && echo "    $f: $(cat $f)"; done
} >> $LOG
for f in /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy; do [ -f "$f" ] && rm -f "$f" && echo "--- removed leftover $f after recording it" >> $LOG; done
$Q qvm-run -q --pass-io $R 'mv ~/qvm-create-windows-qube/post.l7b-off ~/qvm-create-windows-qube/post && ls ~/qvm-create-windows-qube' >> $LOG 2>&1
$Q qvm-kill $W > /dev/null 2>&1; $Q qvm-remove -f $W >> $LOG 2>&1
echo "--- restored post/, removed qube $W; done $(date -u +%T)" >> $LOG
