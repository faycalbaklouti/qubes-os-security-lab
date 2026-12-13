#!/bin/bash
# Limits of the redirect problem on the unfixed package: what a deny rule for the named
# RemoteVM does, and what happens when the caller names a qube the relay does not serve.
. /root/adv20/run/poc-lib.sh
header
qvm-check -q air-other 2> /dev/null || qvm-create --class RemoteVM --label red \
    --property relayvm=a20-drop --property transport_rpc=qubesair.SSHProxy air-other
echo "air-other: RemoteVM, relayvm=$(qvm-prefs air-other relayvm) (a20-relay does not serve it)"
grep -n -E 'denyvault|otherrelay' /etc/qubes/policy.d/30-adv20.policy | sed 's/^/  policy: /'
echo
echo "== An explicit deny for the RemoteVM the caller names"
run_case L1-deny-for-named-remotevm a20-work "qrexec-client-vm a20-vault-remote test.Where+denyvault"
run_case L1c-same-service-other-remotevm a20-work "qrexec-client-vm a20-drop-remote test.Where+denyvault"
echo "== The caller names a qube that the resolved target's relay does not serve (documented qubesair.SSHProxy script)"
run_case L2-remotevm-behind-another-relay a20-work "qrexec-client-vm air-other test.Where+otherrelay"
run_case L3-local-qube-named a20-work "qrexec-client-vm a20-vault test.Where+otherrelay"
echo "relay qube's QubesDB /remote entries:"
qvm-run -q -p --no-gui a20-relay 'qubesdb-list /remote/ | sed "s/^/  /"' < /dev/null
