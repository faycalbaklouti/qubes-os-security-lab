set -u
LANE=<lane>
exec 9>/root/e2e/LOCK
flock 9
echo "== $(date -u +%FT%TZ) $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id): lock held"
echo "clockvm now: $(qubes-prefs | grep -E '^clockvm ' | tr -s ' ')"
qubes-prefs --help 2>&1 | grep -iE 'default|-D' | head -3
qubes-prefs --default clockvm; echo "qubes-prefs --default clockvm rc=$?"
echo "clockvm after: $(qubes-prefs | grep -E '^clockvm ' | tr -s ' ')"
echo "$(date -u +%FT%TZ) $LANE FIX reset clockvm to its default (it was default None before the test; the end of the test had set None explicitly)" >> /root/e2e/SWAP.log
tail -n 2 /root/e2e/SWAP.log
echo "== $(date -u +%FT%TZ) lock released"
