#!/bin/bash
set -u
L=/root/completion-20261212/exp-u66-ver
RPM=$L/qubes-template-openbsd-8-8.0.2-1.noarch.rpm
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run xl info free_memory

say "take /root/e2e/LOCK"
exec 9>/root/e2e/LOCK
flock -w 3600 9 || { echo "LOCK not taken"; exit 1; }
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) EXP-U66-ver START reinstall openbsd-8 (drop 2) with --skip-start after its slow first boots were killed by start timeouts; no dom0 package change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

say "remove the template whose boots were killed"
run qvm-kill openbsd-8
run qvm-template --yes remove openbsd-8
qvm-check openbsd-8 >/dev/null 2>&1 && run qvm-remove -f openbsd-8
run qvm-check openbsd-8

say "reinstall without the post-install start, then give the first boot room"
T0=$(date +%s)
run qvm-template --yes --keyring "$L/RPM-GPG-KEY-qubes-bsd-guests" install --skip-start "$RPM"
echo "install took $(( $(date +%s) - T0 )) s"
run qvm-features openbsd-8
run qvm-prefs openbsd-8 qrexec_timeout 3600
run qvm-prefs openbsd-8 memory 1024
run qvm-prefs openbsd-8 maxmem 1024
qvm-features openbsd-8 qrexec >/dev/null 2>&1 || run qvm-features openbsd-8 qrexec 1
run ls /etc/qubes/repo-templates /etc/qubes/repo-templates/keys
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) EXP-U66-ver END reinstall done; /etc/qubes/repo-templates untouched" >> /root/e2e/SWAP.log
flock -u 9; exec 9>&-
echo "L1B-DONE"
