#!/bin/bash
# chain-before2.sh: remaining stock runs (lane EXP-U14-ver)
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver
rm -f /home/user/exp-u14-ver-shots/REQ
bash $U/run-t02.sh before prohibit prohibit-empty > $D/t02-before-prohibit.log 2>&1
{
  echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  echo "## lab-only: remove the Whonix qubes, so this lab matches an install without Whonix"
  for q in anon-whonix whonix-workstation-18-dvm sys-whonix whonix-workstation-18 whonix-gateway-18; do
    qvm-check -q $q 2>/dev/null || continue
    qvm-kill $q 2>/dev/null
    echo "\$ qvm-remove -f $q"; qvm-remove -f $q 2>&1 | sed 's/^/  /'
  done
  echo "qubes left: $(qvm-ls --raw-list | tr '\n' ' ')"
  echo "qubes tagged anon-gateway or whonix-updatevm: [$(qvm-ls --raw-list --tags anon-gateway --tags whonix-updatevm | tr '\n' ' ')]"
} > $D/whonix-removal.log 2>&1
bash $U/run-t04.sh before proxy > $D/t04-before-proxy.log 2>&1
bash $U/run-t03.sh new-dvm clone-dvm issue-10754 refused-delete internal-set internal-unset eq > $D/t03-before.log 2>&1
echo CHAIN_BEFORE2_DONE > $D/chain-before2.done
