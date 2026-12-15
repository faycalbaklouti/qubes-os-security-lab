set -u
echo "== $(date -u +%FT%TZ) $(uname -r) up $(cut -d" " -f1 /proc/uptime)s"
echo "-- 1. leftover lane I file"
findmnt -no FSTYPE /tmp | sed "s/^/tmp fstype: /"
if [ -e /tmp/lanei-wg.sh.gz ] || [ -e /tmp/lanei-wg.sh ]; then
    ls -la /tmp/lanei-wg.sh.gz /tmp/lanei-wg.sh 2>/dev/null
    rm -f /tmp/lanei-wg.sh.gz /tmp/lanei-wg.sh && echo "removed"
else
    echo "absent: /tmp/lanei-wg.sh.gz /tmp/lanei-wg.sh"
fi
echo "-- 2. clockvm"
for i in $(seq 1 30); do systemctl is-active -q qubesd && break; sleep 20; done
echo "qubesd: $(systemctl is-active qubesd)"
cv=$(timeout 120 qubes-prefs clockvm); echo "clockvm before: ${cv:-<error>}"
if [ -n "$cv" ] && [ "$cv" != "sys-net" ]; then
    timeout 120 qubes-prefs clockvm sys-net && echo "set clockvm sys-net"
    echo "clockvm after: $(timeout 120 qubes-prefs clockvm)"
fi
grep -o "<property name=\"clockvm\">[^<]*" /var/lib/qubes/qubes.xml | sed "s/^/qubes.xml: /"
echo CHECKS_DONE
