systemctl show -p RuntimeWatchdogUSec -p RebootWatchdogUSec -p KExecWatchdogUSec
ls -l /dev/watchdog* 2>&1
for w in /sys/class/watchdog/watchdog*; do
	[ -e "$w" ] || continue
	echo "$w: identity=$(cat "$w/identity") timeout=$(cat "$w/timeout" 2>/dev/null) state=$(cat "$w/state" 2>/dev/null)"
done
lsmod | grep -i -E 'wdt|tco' || echo "no watchdog module loaded"
grep -h -i watchdog /etc/systemd/system.conf /etc/systemd/system.conf.d/* 2>/dev/null | grep -v '^#' || echo "no watchdog setting in system.conf"
journalctl -b -k --no-pager 2>/dev/null | grep -i -E 'watchdog|tco' | head -n 5
