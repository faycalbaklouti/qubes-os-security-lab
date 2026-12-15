echo "# host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
echo "# sys-whonix template: $(qvm-prefs sys-whonix template)"
qvm-run -q -p -u root sys-whonix 'set -x
dpkg-query -W sdwdate helper-scripts
cat /var/lib/sdwdate/time-replay-protection-utc-unixtime; echo
/usr/bin/minimum-unixtime-show 2>&1
date -u +%s
cat /usr/lib/qubes-bind-dirs.d/40_sdwdate.conf
grep -n "CONSENSUS_FAST_GRACE\|consensus_valid_until_unixtime)" /usr/lib/python3/dist-packages/sdwdate/timesanitycheck.py
grep -n "def time_replay_protection_file_write" -A12 /usr/lib/python3/dist-packages/sdwdate/sdwdate.py
findmnt /var/lib/sdwdate' 2>&1
