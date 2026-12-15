#!/bin/bash
# qubetest.sh <qube> [pool]: normal use, create a qube if needed, start it and run a command in it
set -u
Q=${1:?qube}
POOL=${2:-}
if ! qvm-check -q "$Q" 2>/dev/null; then
    # shellcheck disable=SC2086
    qvm-create ${POOL:+-P $POOL} --class AppVM --template fedora-44-xfce --label green --property netvm="" --property memory=600 --property maxmem=600 "$Q" && qvm-prefs "$Q" qrexec_timeout 1800
fi
qvm-volume list "$Q" 2>/dev/null | head -5
out=$(timeout 1900 qvm-start "$Q" 2>&1 && qvm-run --pass-io "$Q" 'echo "QUBE_OK $(hostname) $(uname -r)"' 2>&1)
echo "$out"
qvm-ls --running --raw-data --fields NAME,STATE,CLASS | sort
qvm-shutdown --wait "$Q"
case $out in *"QUBE_OK $Q "*) exit 0 ;; *) echo "QUBE_FAILED $Q"; exit 1 ;; esac
