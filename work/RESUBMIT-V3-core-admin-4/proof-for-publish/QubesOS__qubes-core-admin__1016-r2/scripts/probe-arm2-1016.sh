set -u
echo "== $(date -u +%FT%TZ) logs around three cases of arm 2 (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)); installed $(rpm -q qubes-core-dom0)"
echo "--- dom0 cron and timers that run qvm-sync-clock"
grep -rl "sync-clock" /etc/cron.d /etc/cron.hourly /usr/lib/systemd/system /etc/systemd/system 2>/dev/null | while read f; do echo "$f: $(grep -v '^#' "$f" | grep -E 'sync-clock|OnCalendar|OnUnitActiveSec|^[0-9*]' | tr '\n' ' ')"; done
journalctl --since '2026-12-14 22:55:50' --until '2026-12-14 23:03:30' --no-pager -o short-iso 2>/dev/null | grep -iE 'CROND|cron|sync-clock' | cut -c1-200 | head -8
echo "--- dom0 journal, arm 2 case 3 (24 calls at once, 22:56:00-22:57:45): qrexec lines"
journalctl --since '2026-12-14 22:56:00' --until '2026-12-14 22:57:45' --no-pager -o short-iso 2>/dev/null | grep -iE 'qrexec|vchan|gntalloc|grant|GetDate' | cut -c1-220 | sort | uniq -c | sort -rn | head -14
echo "--- dom0 journal, arm 1 case 3 (22:45:25-22:46:50), for comparison"
journalctl --since '2026-12-14 22:45:25' --until '2026-12-14 22:46:50' --no-pager -o short-iso 2>/dev/null | grep -iE 'qrexec|vchan|gntalloc|grant|GetDate' | cut -c1-220 | sort | uniq -c | sort -rn | head -10
echo "--- test-clock journal around arm 2 case 11 (23:02:00-23:03:40)"
timeout 60 qvm-run --pass-io --no-gui -u root test-clock "journalctl --since '2026-12-14 23:02:00' --until '2026-12-14 23:03:40' --no-pager -o short-iso | grep -viE 'audit|pam_unix|systemd-logind' | cut -c1-200 | tail -25; echo; echo mode now: \$(cat /home/user/clock-mode); ls -la /home/user/normal-in.sh" < /dev/null 2>&1
echo "--- test-call1 journal around arm 2 case 11"
timeout 60 qvm-run --pass-io --no-gui -u root test-call1 "journalctl --since '2026-12-14 23:02:00' --until '2026-12-14 23:03:40' --no-pager -o short-iso | grep -iE 'qrexec|refused|error|fail' | cut -c1-200 | sort | uniq -c | sort -rn | head -10" < /dev/null 2>&1
echo "--- the last burst file (written by the running arm 3 if it reached case 3)"
ls -la --time-style=+%T /root/prtest/run/burst.out; sort -n /root/prtest/run/burst.out | sed 's/[0-9]\{4\}-[0-9-]*T[0-9:,]*+00:00\$/<date>/' | awk '{print $1, $2, $3, $4}' | tr '\n' ';' | cut -c1-900
