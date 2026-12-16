#!/bin/bash
D=/root/e2e/RV3GA
{
echo "waiting for /root/e2e/LOCK.display since $(date -u +%T)"
flock -o -w 21600 /root/e2e/LOCK.display bash -c "
  echo \"\$(date -u +%FT%TZ) RESUBMIT-V3-gui-agent-linux NOTE START: throwaway qubes e2e-rv3ga-* (AppVMs on fedora-44-xfce and debian-13-xfce, test builds of qubes-gui-agent installed only in their non-persistent root, for PR 280); no dom0 package change (boot_id \$(cat /proc/sys/kernel/random/boot_id), KSM run=\$(cat /sys/kernel/mm/ksm/run))\" >> /root/e2e/SWAP.log
  echo lock taken \$(date -u +%T); bash $D/ssaver.sh off
  bash $D/t280v3.sh fedora gamain ga280v3 gamain ga280v3 gamain ga280v3
  bash $D/t280v3.sh debian debmain deb280v3 debmain
  rm -rf /var/tmp/rv3ga; bash $D/ssaver.sh on; echo lock released \$(date -u +%T)
  echo \"\$(date -u +%FT%TZ) RESUBMIT-V3-gui-agent-linux NOTE END: removed the throwaway qubes e2e-rv3ga-* (\$(qvm-ls --raw-list | grep -c '^e2e-rv3ga-') left); no dom0 package change\" >> /root/e2e/SWAP.log"
echo DONE
} > $D/run.log 2>&1
