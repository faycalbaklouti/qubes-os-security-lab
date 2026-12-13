#!/bin/bash
# Two Qubes OS systems, documented qubesair.SSHProxy transport: direct and redirected calls.
# Run in dom0 of the calling system; the other system's side is read with gui-evidence-b.sh.
. /root/adv20/run/poc-lib.sh
header
grep -n -E 'air(direct|redirect|strict)' /etc/qubes/policy.d/30-adv20.policy | sed 's/^/  local policy: /'
echo
run_case AIR1-control-direct a20-work "qrexec-client-vm air-vault test.Where+airdirect"
run_case AIR2-redirect a20-work "qrexec-client-vm air-vault test.Where+airredirect"
run_case AIR2c-redirect-same-name a20-work "qrexec-client-vm air-drop test.Where+airredirect"
run_case AIR3-redirect-other-system-refuses-vault a20-work "qrexec-client-vm air-vault test.Where+airstrict"
