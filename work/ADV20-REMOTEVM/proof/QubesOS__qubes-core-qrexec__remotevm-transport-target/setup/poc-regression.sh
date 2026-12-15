#!/bin/bash
# Must-keep-working list for the RemoteVM transport-target fix (no dialog needed).
# Run in dom0 after setup; the same script runs on the stock and the patched package.
. /root/adv20/run/poc-lib.sh
header

clear_incoming() {
    for q in a20-vault a20-drop; do
        qvm-run -q --no-gui "$q" 'rm -rf /home/user/QubesIncoming' < /dev/null
    done
}
show_incoming() {
    for q in a20-vault a20-drop; do
        echo "    [$q]\$ find /home/user/QubesIncoming -type f"
        qvm-run -q -p --no-gui "$q" 'find /home/user/QubesIncoming -type f 2>/dev/null | sed "s/^/      /"; true' < /dev/null
    done
    echo
}

echo "== Ordinary calls between local qubes"
run_case R1-local-allow a20-work "qrexec-client-vm a20-vault test.Where+local"
run_case R2-local-deny a20-work "qrexec-client-vm a20-vault test.Where+localdeny"
run_case R3-local-redirect a20-work "qrexec-client-vm a20-vault test.Where+localredir"
run_case R4-dom0-target a20-work "qrexec-client-vm dom0 test.WhoAmI+local"
run_case R5-stock-default-target-to-dom0 a20-work "qrexec-client-vm @default qubes.GetDate"
clear_incoming
run_case R6-stock-filecopy-local a20-work "qvm-copy-to-vm a20-drop /home/user/adv20-note.txt"
show_incoming

echo "== Default @dispvm behaviour"
run_case R7-default-dispvm a20-work "qrexec-client-vm @dispvm test.Where+dvm"
run_case R8-named-dispvm a20-work "qrexec-client-vm @dispvm:a20-dvm test.Where+dvmnamed"

echo "== RemoteVM calls that already worked"
run_case R9-remotevm-direct a20-work "qrexec-client-vm a20-vault-remote test.Where+direct"
run_case R10-remote-to-local a20-relay "qrexec-client-vm --source-qube=a20-work-remote a20-vault test.Where+b1"
clear_incoming
run_case R11-stock-filecopy-to-remotevm a20-work "qvm-copy-to-vm a20-drop-remote /home/user/adv20-note.txt"
show_incoming
