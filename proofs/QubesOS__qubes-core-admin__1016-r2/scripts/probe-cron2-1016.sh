set -u
echo "== $(date -u +%FT%TZ) dom0 journal 22:59:00-23:04:00 with monotonic times (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id))"
journalctl --since '2026-12-14 22:59:00' --until '2026-12-14 23:04:00' --no-pager -o short-monotonic 2>/dev/null | grep -iE 'CROND|sync-clock|hwclock|time has been changed|Time has been changed|clock|systemd-timedated|chronyd|date -' | grep -viE 'pam_unix|audit|clockvm=' | cut -c1-200 | head -40
echo "--- the same with wallclock and monotonic for the policy lines of qvm-sync-clock calls (from dom0, no policy line) and the qrexec-client starts"
journalctl --since '2026-12-14 22:59:00' --until '2026-12-14 23:04:00' --no-pager -o short-monotonic 2>/dev/null | grep -iE 'Time has|time change|systemd\[1\]: .*(clock|time)' | head -20
