#!/bin/bash
# Runs steps.txt, then checks.txt, as the dom0 user; writes run.log and checks.log.
cd "$(dirname "$0")"
{
  echo "# $(date -u +%FT%TZ) QubesOS/qubes-issues#11377: the issue's steps, run as written, as the dom0 user"
  echo "# $(cat /etc/qubes-release); $(rpm -q qubes-core-qrexec-dom0 qubes-core-dom0 | tr '\n' ' '); xen $(xl info | awk '/^xen_version/ {print $3}'); dom0 kernel $(uname -r); KSM run=$(cat /sys/kernel/mm/ksm/run)"
  sudo -u user bash runsteps.sh steps.txt
  echo "# $(date -u +%FT%TZ) end"
} > run.log 2>&1
{
  echo "# $(date -u +%FT%TZ) after the steps"
  sudo -u user bash runsteps.sh checks.txt
  echo "# $(date -u +%FT%TZ) end"
} > checks.log 2>&1
echo RUNDONE
