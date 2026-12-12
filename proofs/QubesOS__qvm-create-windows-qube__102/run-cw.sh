#!/bin/bash
# run-cw.sh <base|pr>: QubesOS/qvm-create-windows-qube#102 cleanup check. Runs the real qvm-create-windows-qube
# (base 3da35c5 or PR head 4f27f29) to create a Windows qube; as soon as the temporary qubes.Filecopy policy
# file appears (post-QWT stage) it waits 15 s and sends SIGINT to the script's process group, as Ctrl-C in a
# terminal does. Then it records which policy files are left in /etc/qubes/policy.d.
V=$1; L=/root/e2e/L7; D=$L/l7b-102; Q=$L/qw; W=e2e-l7-c102$V; LOG=$D/cw-$V.log
{
echo "=== qvm-create-windows-qube $V ($(sha256sum $D/l7b-qcwq.$V | cut -c1-64)) $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "--- before: $(ls /etc/qubes/policy.d | grep -c qvm-create-windows-qube) qvm-create-windows-qube policy files in /etc/qubes/policy.d"
echo "--- dom0# RESOURCES_QUBE=e2e-l7-winmgmt qvm-create-windows-qube -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml $W"
} > $LOG
cd /root
python3 $D/sigdfl.py env RESOURCES_QUBE=e2e-l7-winmgmt bash $D/l7b-qcwq.$V -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml $W < /dev/null >> $LOG 2>&1 &
pid=$!
pf=""
for i in $(seq 7200); do
  pf=$(ls /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy 2>/dev/null | head -1)
  [ -n "$pf" ] && break
  kill -0 $pid 2>/dev/null || break
  sleep 1
done
if [ -n "$pf" ]; then
  echo "--- $(date -u +%T) temporary policy file appeared: $pf: $(cat $pf)" >> $LOG
  sleep 15
  echo "--- $(date -u +%T) sending SIGINT to the process group of the script (pid $pid), as Ctrl-C does" >> $LOG
  kill -INT -- -$pid
else
  echo "--- script ended before the policy stage" >> $LOG
fi
wait $pid; rc=$?
sleep 3
{
echo "--- script exit code: $rc"
echo "--- after: policy files left in /etc/qubes/policy.d:"
ls -la /etc/qubes/policy.d/ | grep qvm-create-windows-qube || echo "    none"
for f in /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy; do [ -f "$f" ] && echo "    $f: $(cat $f)"; done
} >> $LOG
# clean up what the run left (the leftover file is the observation, keep a copy in the log only)
for f in /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy; do [ -f "$f" ] && rm -f "$f" && echo "--- removed leftover $f after recording it" >> $LOG; done
$Q qvm-kill $W > /dev/null 2>&1; $Q qvm-remove -f $W >> $LOG 2>&1
echo "--- removed qube $W; done $(date -u +%T)" >> $LOG
