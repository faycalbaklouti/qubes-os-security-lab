export RELAY=a20-relay
. /root/adv20/run/poc-lib.sh
header
echo "== Two Qubes OS systems, documented qubesair.SSHProxy transport (stock packages on both)"
grep -n -E 'air(direct|redirect|ask)' /etc/qubes/policy.d/30-adv20.policy | sed 's/^/  local policy: /'
echo
run_case AIR1-control-direct a20-work "qrexec-client-vm air-vault test.Where+airdirect"
run_case AIR2-redirect a20-work "qrexec-client-vm air-vault test.Where+airredirect"
run_case AIR2c-redirect-same-name a20-work "qrexec-client-vm air-drop test.Where+airredirect"

