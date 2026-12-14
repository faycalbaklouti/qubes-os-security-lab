#!/bin/bash
# qubetest.sh <qube>: normal use, start a qube and run a command in it
set -u
Q=${1:-e2e-rev255-vm}
qvm-check -q "$Q" 2>/dev/null || { qvm-create --class AppVM --template fedora-44-xfce --label green --property netvm="" --property memory=600 --property maxmem=600 "$Q" && qvm-prefs "$Q" qrexec_timeout 1800; }
timeout 1900 qvm-start "$Q" && qvm-run --pass-io "$Q" 'echo "QUBE_OK $(hostname) $(uname -r)"'
qvm-ls --running --raw-data --fields NAME,STATE,CLASS | sort
qvm-shutdown --wait "$Q"
