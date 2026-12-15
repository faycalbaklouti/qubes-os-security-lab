#!/bin/bash
# H02-01 part B, impact check: which dom0 services can a RemoteVM reach under the
# stock policy, and what do two of them do with the wrong source name?
. /root/adv20/run/poc-lib.sh
header
TPL=$(qvm-prefs a20-relay template)

echo "== dom0 services the installed policy allows for a call relayed from RemoteVM a20-work-remote"
python3 /root/adv20/run/partb-probe.py 2> /dev/null
echo

state() {
    echo "  $1: updates-available on a20-relay=[$(qvm-features a20-relay updates-available 2> /dev/null)]" \
        "$TPL=[$(qvm-features "$TPL" updates-available 2> /dev/null)]" \
        "a20-work-remote=[$(qvm-features a20-work-remote updates-available 2> /dev/null)]"
}
echo "== qubes.NotifyUpdates, called for the RemoteVM through its relay"
saved=$(qvm-features "$TPL" updates-available 2> /dev/null)
state before
run_case B3-stock-notifyupdates a20-relay "echo 1 | qrexec-client-vm --source-qube=a20-work-remote dom0 qubes.NotifyUpdates"
state after
if [ -n "$saved" ]; then qvm-features "$TPL" updates-available "$saved"; else qvm-features --unset "$TPL" updates-available; fi
qvm-features --unset a20-relay updates-available 2> /dev/null
state restored
echo

echo "== qubes.ReceiveUpdates, the stock dom0 service that checks its caller by name (UpdateVM: $(qubes-prefs updatevm))"
run_case B4-stock-receiveupdates a20-relay "qrexec-client-vm --source-qube=a20-work-remote dom0 qubes.ReceiveUpdates < /dev/null"
echo "  dom0 journal, what the service said:"
journalctl -b --no-pager -o cat \
    | awk -v m="ADV20 CASE B4-stock-receiveupdates BEGIN" 'index($0, m) {buf = ""; f = 1; next} f {buf = buf $0 "\n"} END {printf "%s", buf}' \
    | grep -i 'not allowed to send dom0 updates' | sed 's/^/    /'
