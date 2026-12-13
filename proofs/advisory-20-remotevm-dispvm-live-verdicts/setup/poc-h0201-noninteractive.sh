#!/bin/bash
# H02-01 live check without the ask dialog: which RemoteVM does the transport RPC get?
# Run in dom0 after setup (qubes a20-*, policy 30-adv20.policy).
. /root/adv20/run/poc-lib.sh
header

echo "== Part A: RemoteVM target named by the policy vs the one the transport gets"
run_case A1-control-direct a20-work "qrexec-client-vm a20-vault-remote test.Where+direct"
run_case A2-redirect a20-work "qrexec-client-vm a20-vault-remote test.Where+redirect"
run_case A2c-redirect-same-name a20-work "qrexec-client-vm a20-drop-remote test.Where+redirect"
run_case A3-redirect-from-default a20-work "qrexec-client-vm @default test.Where+default"

echo "== Part B: source name a dom0 service sees for a call relayed from a RemoteVM"
run_case B1-control-vm-target a20-relay "qrexec-client-vm --source-qube=a20-work-remote a20-vault test.Where+b1"
run_case B2-dom0-target a20-relay "qrexec-client-vm --source-qube=a20-work-remote dom0 test.WhoAmI+remote"
