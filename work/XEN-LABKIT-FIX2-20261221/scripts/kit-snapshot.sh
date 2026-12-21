#!/bin/bash
# kit-snapshot.sh LABEL - read-only record of the live kit: its files, its VMs and their ports.
set -u
K=/srv/qubes-lab/xenlab
echo "=== kit snapshot $1 at $(date -u +%FT%TZ) on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "--- sha256 of the kit's script, README and build files"
(cd "$K" && find bin build README.md -type f -print0 | sort -z | xargs -0 sha256sum)
echo "--- run/.lock"
stat -c '%n size=%s mtime=%y' "$K/run/.lock"
echo "--- xenlab list (the kit's own script)"
xenlab list
echo "--- running kit VMs: pid, start time, ports held (ss), and their run files"
for d in "$K"/run/*/; do
	n=$(basename "$d")
	pid=$(cat "$d/qemu.pid" 2> /dev/null) || continue
	[ -r "/proc/$pid/cmdline" ] || continue
	tr '\0' '\n' < "/proc/$pid/cmdline" | grep -qxF "xenlab-$n,process=xenlab-$n" || continue
	echo "$n pid=$pid started=$(ps -o lstart= -p "$pid") port_file=$(cat "$d/port")" \
		"listens=$(ss -Htlnp | awk -v p="pid=$pid," 'index($0, p) { print $4 }' | tr '\n' ' ')"
	echo "  info sha256 $(sha256sum < "$d/info" | cut -c1-16) mtime $(stat -c %y "$d/info")"
done
echo "--- all kit-range listeners"
ss -Htlnp '( sport >= :22400 and sport <= :22499 )' | awk '{ print $4, $6 }'
echo "--- host: ksm_run $(cat /sys/kernel/mm/ksm/run), $(grep MemAvailable /proc/meminfo | tr -s ' '), root fs $(df -h --output=avail / | tail -1 | tr -d ' ') free"
