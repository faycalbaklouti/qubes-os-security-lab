#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
FW=e2e-u54-fw; OB=e2e-u54-obsd; T=openbsd-8
counters() { echo "\$ (in $FW) packets from $OB so far"; qvm-run -p -u root $FW 'nft list set ip u54 seen | grep -E "counter|elements"; nft list set ip u54 seenother | grep -E "counter|elements"; echo "[end of counters]"' < /dev/null; }

say "an app qube started from a template whose /etc/rc.conf.local is as shipped (ntpd not switched off)"
run cat /proc/sys/kernel/random/boot_id
run date -u
run qvm-ls --raw-data --fields NAME,STATE $T $OB
qvm-check -q --running $T && { echo "ABORT: the template is still running"; echo "G2-RESULT abort"; exit 1; }
run qvm-features --unset $OB service.qubes-update-check
run qvm-features --unset $OB service.qubes-user-doas
run qvm-service $OB
run qvm-prefs $OB qrexec_timeout 600
qvm-run -p -u root $FW 'nft flush set ip u54 seen; nft flush set ip u54 seenother; echo counters-cleared' < /dev/null
T0=$(date +%s); run qvm-start $OB; echo "start took $(( $(date +%s) - T0 )) s"
qvm-check -q --running $OB || { echo "ABORT: the qube did not start"; echo "G2-RESULT abort"; exit 1; }
counters
run qvm-run -p -u root $OB 'date -u; cat /etc/rc.conf.local; grep ntpd /var/log/daemon | tail -n 12; grep -E "clock VM|ntpd" /var/log/qubes/qubes-late.log | tail -n 4; pgrep -lf ntpd; echo "ntpd running: rc=$?"; grep -E "qubes-setup-network" /var/log/messages | tail -n 1'
echo "waiting 60 s"; sleep 60
counters
run qvm-run -p -u root $OB 'grep ntpd /var/log/daemon | tail -n 12'
run qvm-shutdown --wait --timeout 180 $OB
echo "G2-RESULT done"
