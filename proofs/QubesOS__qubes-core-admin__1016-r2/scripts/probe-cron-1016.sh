set -u
echo "== $(date -u +%FT%TZ) dom0 journal around the hourly qvm-sync-clock of 23:00 during arm 2 (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)); installed $(rpm -q qubes-core-dom0)"
journalctl --since '2026-12-14 22:59:40' --until '2026-12-14 23:02:10' --no-pager -o short-iso-precise 2>/dev/null | grep -iE 'CROND|sync-clock|GetDate|qrexec|test-clock|qubesd|libxl|timed out|Start|Shut|pause' | grep -viE 'pam_unix|audit' | cut -c1-230 | head -70
