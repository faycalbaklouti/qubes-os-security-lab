#!/bin/bash
echo "### 15-cycle-journal $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
journalctl --list-boots --no-pager | tail -6
J=$(journalctl -b ab8c41f7dc354407afbd15ecee30cfd2 -q --no-pager --since '2026-12-14 14:27:37' --until '2026-12-14 14:29:30')
echo "journal lines in window: $(wc -l <<<"$J")"
echo "export/import cycle (boot ab8c41f7, 14:27:37-14:29:30), udev debug log:"
echo "  zvol_is_qubes_volume runs printing 1: $(grep -c "zvol_is_qubes_volume /dev/zd[0-9]*'(out) '1'" <<<"$J")"
echo "  zvol_is_qubes_volume runs printing 0: $(grep -c "zvol_is_qubes_volume /dev/zd[0-9]*'(out) '0'" <<<"$J")"
echo "  zvol_id (60-zvol.rules) runs that succeeded: $(grep -c "Process '/usr/lib/udev/zvol_id /dev/zd[0-9]*' succeeded" <<<"$J")"
echo "  runs that failed (helper or zvol_id): $(grep -c -E "zvol_(id|is_qubes_volume) /dev/zd[0-9]*' failed" <<<"$J")"
echo "  'Unknown error 512' lines: $(grep -c 'Unknown error 512' <<<"$J")"
