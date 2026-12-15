#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
FW=e2e-u54-fw; OB=e2e-u54-obsd

say "after the update check has run in the OpenBSD app qube (service switched on by hand)"
run cat /proc/sys/kernel/random/boot_id
run date -u
run qvm-run -p -u root $OB 'uptime; tail -n 6 /var/log/qubes/qubes-update-check.log; grep qubes-update-check /var/log/messages | tail -3'
say "what the qube sent since this boot (counters in the network qube; nothing else was run in the qube except one file copy)"
run qvm-run -p -u root $FW 'nft list set ip u54 seen; nft list set ip u54 seenother'
run qvm-run -p $OB 'host -W 3 cdn.openbsd.org | head -3'
say "what dom0 now knows"
run qvm-features openbsd-8 updates-available
run qvm-features $OB updates-available
echo "E2-RESULT done"
