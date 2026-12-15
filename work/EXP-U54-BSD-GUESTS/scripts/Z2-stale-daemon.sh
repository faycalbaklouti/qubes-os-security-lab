#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
{
echo
echo "### a qrexec daemon of the removed network qube was still running (its Xen domain and its qube entry were gone)"
date -u
for p in $(pgrep -f 'qrexec-daemon .* e2e-u54-'); do
	echo "\$ ps -o pid,ppid,etimes,args -p $p"; ps -o pid,ppid,etimes,args -p "$p" | cut -c1-160
	echo "\$ kill $p"; kill "$p"; echo "[rc=$?]"
done
sleep 3
echo "\$ pgrep -af 'qrexec-daemon .* e2e-u54-'"; pgrep -af 'qrexec-daemon .* e2e-u54-'; echo "[rc=$? ; 1 means none left]"
echo "\$ xl list | grep -c u54"; xl list | grep -c u54
} >> "$L/Z-cleanup.log" 2>&1
tail -n 12 "$L/Z-cleanup.log" | cut -c1-200
