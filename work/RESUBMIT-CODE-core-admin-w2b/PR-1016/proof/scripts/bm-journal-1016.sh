set -u
echo "== $(date -u +%FT%TZ) journal of the bursts on $(hostname) (boot_id $(cat /proc/sys/kernel/random/boot_id)), read only"
echo "--- policy lines per second for calls from the caller qube (one line per call that reached dom0's policy check)"
journalctl --since '2026-12-15 03:40:56' --until '2026-12-15 03:41:29' --no-pager -o short-iso 2>/dev/null | grep 'test-call' | grep -c 'allowed to dom0' | sed 's/^/    total allowed: /'
journalctl --since '2026-12-15 03:40:56' --until '2026-12-15 03:41:29' --no-pager -o short-iso 2>/dev/null | grep 'test-call' | grep 'allowed to dom0' | cut -c12-19 | uniq -c | sed 's/^/    /'
echo "--- other qrexec lines in that window (refusals, errors, limits)"
journalctl --since '2026-12-15 03:40:56' --until '2026-12-15 03:41:29' --no-pager -o short-iso 2>/dev/null | grep -iE 'qrexec|vchan|refus|denied|limit|error|fail' | grep -v 'allowed to dom0' | cut -c1-220 | sort | uniq -c | sort -rn | head -15
