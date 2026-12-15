#!/bin/bash
# H02-01 part B, one more impact check: qubes.ReceiveUpdates accepts only the UpdateVM,
# by name. What happens when the relay qube is also the UpdateVM?
# Changes the global updatevm preference for the duration of the check and restores it.
. /root/adv20/run/poc-lib.sh
header
OLD=$(qubes-prefs updatevm)
sed -n '62,67p' /etc/qubes-rpc/qubes.ReceiveUpdates | sed 's/^/  qubes.ReceiveUpdates: /'
echo
echo "== UpdateVM is $OLD (not the relay)"
run_case B4-receiveupdates-relay-is-not-updatevm a20-relay "qrexec-client-vm --source-qube=a20-work-remote dom0 qubes.ReceiveUpdates < /dev/null"
qubes-prefs updatevm a20-relay
echo "== UpdateVM set to $(qubes-prefs updatevm) (the relay)"
run_case B5-receiveupdates-relay-is-updatevm a20-relay "qrexec-client-vm --source-qube=a20-work-remote dom0 qubes.ReceiveUpdates < /dev/null"
qubes-prefs updatevm "$OLD"
echo "updatevm restored to $(qubes-prefs updatevm)"
