#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
FW=e2e-u54-fw; OB=e2e-u54-obsd; LIN=e2e-u54-lin; POL=/etc/qubes/policy.d/20-e2e-u54.policy

say "what dom0 tells a qube about the update check by default"
run cat /proc/sys/kernel/random/boot_id
run date -u
run qubes-prefs check_updates_vm
run qvm-service $OB
run qubesdb-list -d $OB /qubes-service/
run qubesdb-read -d $OB /qubes-service/qubes-update-check
run qubesdb-read -d $LIN /qubes-service/qubes-update-check
run qvm-run -p $LIN 'systemctl is-active qubes-update-check.timer; systemctl list-timers qubes-update-check.timer --no-pager | sed -n 1,3p'
run qvm-run -p -u root $OB 'grep -h update_check /var/log/qubes/qubes-late.log | tail -1; pgrep -lf qubes-update-check-loop; echo "update check loop running: rc=$?"'
run qvm-features openbsd-8 updates-available

say "switch both services on for this qube and restart it"
run qvm-shutdown --wait --timeout 180 $OB
run qvm-service $OB qubes-update-check on
run qvm-service $OB qubes-user-doas on
qvm-run -p -u root $FW 'nft flush set ip u54 seen; nft flush set ip u54 seenother; echo counters-cleared' < /dev/null
T0=$(date +%s); run qvm-start $OB; echo "start took $(( $(date +%s) - T0 )) s"
run qvm-run -p -u root $OB 'tail -n 8 /var/log/qubes/qubes-late.log; ls -la /etc/doas.conf; cat /etc/doas.conf; pgrep -lf qubes-update-check-loop'

say "guide check 4 as the normal user, with qubes-user-doas on"
printf 'qubes.Filecopy * %s @default allow target=%s\n' $OB $LIN > $POL
run cat $POL
run qvm-run -p $OB 'echo from-openbsd > ~/note2.txt; qvm-copy --without-progress ~/note2.txt; echo "qvm-copy rc=$?"'
run qvm-run -p $LIN 'ls -la ~/QubesIncoming/e2e-u54-obsd/ && cat ~/QubesIncoming/e2e-u54-obsd/note2.txt'
say "what the user may run as root with that service on"
run qvm-run -p $OB 'doas -n /bin/ksh -c id; echo "shell rc=$?"; doas -n /usr/local/bin/qrexec-client-vm dom0 qubes.VMShell; echo "other call rc=$?"; echo https://example.org | doas -n /usr/local/libexec/qubes/qubes-user-openurl "bad name"; echo "bad target rc=$?"'
run rm -f $POL
echo "started at $(date -u +%T); the update check waits 300 s after boot"
echo "E1-RESULT done"
