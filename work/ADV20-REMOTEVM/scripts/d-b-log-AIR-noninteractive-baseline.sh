echo "  second Qubes OS, dom0 policy daemon (boot_id $(cat /proc/sys/kernel/random/boot_id)):"
journalctl --since "-60min" --no-pager -o cat | awk -v m="ADV20 CASE AIR-noninteractive-baseline BEGIN" 'index($0, m) {buf = ""; f = 1; next} f {buf = buf $0 "\n"} END {printf "%s", buf}' | grep -E '^qrexec: ' | sed 's/^/    /'
