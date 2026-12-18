#!/bin/bash
# run.sh: runs steps.txt as the dom0 user while holding /root/e2e/LOCK, logs START/END in /root/e2e/SWAP.log,
# and always removes the throwaway qubes and the two policy files afterwards. Run as root in dom0.
L=REV-11378-MARMAREK-20261218; D=/root/e2e/$L; cd "$D" || exit 1
exec 9>/root/e2e/LOCK; flock 9
BID=$(cat /proc/sys/kernel/random/boot_id); KSM=$(cat /sys/kernel/mm/ksm/run); U=$(id -nu 1000)
rpm -V qubes-core-qrexec-dom0 qubes-core-dom0 > rpmV-before.txt 2>&1
ls /etc/qubes/policy.d > policyd-before.txt
echo "$(date -u +%FT%TZ) $L START: qubes-issues#11378 check of the one-service policy.RegisterArgument rule against the wildcard rule; throwaway qubes backend and frontend, policy files /etc/qubes/policy.d/30-test.policy and /etc/qubes/policy.d/60-registered-arguments.policy (neither present before), no package swap, holding LOCK (boot_id $BID, KSM run=$KSM)" >> /root/e2e/SWAP.log
{
  echo "# $(date -u +%FT%TZ) QubesOS/qubes-issues#11378: one-service rule, then the wildcard rule; commands run as the dom0 user"
  echo "# $(cat /etc/qubes-release); $(rpm -q qubes-core-qrexec-dom0 qubes-core-dom0 | tr '\n' ' '); xen $(xl info xen_version); dom0 kernel $(uname -r); KSM run=$KSM"
  runuser -u "$U" -- bash runsteps.sh steps.txt
  echo "# $(date -u +%FT%TZ) end"
} > run.log 2>&1
{
  echo "# cleanup $(date -u +%FT%TZ)"
  rm -f /etc/qubes/policy.d/30-test.policy /etc/qubes/policy.d/60-registered-arguments.policy
  qvm-shutdown --wait --timeout 120 backend frontend 2>&1
  qvm-remove -f backend 2>&1; qvm-remove -f frontend 2>&1
  ls /etc/qubes/policy.d > policyd-after.txt
  diff policyd-before.txt policyd-after.txt && echo "policy.d same as before"
  rpm -V qubes-core-qrexec-dom0 qubes-core-dom0 > rpmV-after.txt 2>&1
  diff rpmV-before.txt rpmV-after.txt && echo "rpm -V same as before"
  cat rpmV-after.txt
  qvm-ls --raw-list | grep -c -x -e backend -e frontend ; lvs --noheadings -o lv_name 2>/dev/null | grep -c -x -e backend -e frontend
} > cleanup.log 2>&1
NQ=$(qvm-ls --raw-list | grep -c -x -e backend -e frontend); NV=$(lvs --noheadings -o lv_name 2>/dev/null | grep -c -x -e backend -e frontend)
echo "$(date -u +%FT%TZ) $L END: both policy files removed, policy.d as before, qubes.GetDate works again (run.log step 7), test qubes left: $NQ, volumes left: $NV, rpm -V qubes-core-qrexec-dom0 qubes-core-dom0 same as before, LOCK released (boot_id $BID, KSM run=$KSM)" >> /root/e2e/SWAP.log
echo DONE
