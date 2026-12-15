#!/bin/bash
# OPS-LAB-REBOOT (resume): read-only follow-up in dom0 (where the first sys-net/sys-usb boots stopped, where a mux login spends its time).
export LC_ALL=C
sec() { printf '\n### %s\n' "$*"; }

for v in sys-net sys-usb; do
  f=/var/log/xen/console/guest-$v.log
  sec "$v: last console lines of the boot that started at 22:00 (before the next boot or end of log)"
  n1=$(grep -a -n '\] Linux version' "$f" | awk -F: '/2026-12-12 22:00/ {print $1; exit}')
  n2=$(awk -v s="$n1" 'NR > s && /\] Linux version/ {print NR; exit}' "$f")
  [ -n "$n2" ] || n2=$(( $(wc -l < "$f") + 1 ))
  echo "lines $n1..$((n2 - 1)) of $f"
  sed -n "$(( n2 - 10 )),$(( n2 - 1 ))p" "$f" | cut -c1-170
  echo "-- 'APIC: Switch to symmetric' and 'Run /init' in that boot:"
  sed -n "${n1},$(( n2 - 1 ))p" "$f" | grep -a -E 'APIC: Switch to symmetric|Run /init|Reached target .*Basic' | cut -c1-140
done

sec "one mux login (23:34:38 Accepted, answered 23:36:05): dom0 journal in that window"
journalctl -b 0 --no-pager -o short-iso --since "2026-12-12 23:34:30 UTC" --until "2026-12-12 23:36:10 UTC" | grep -v -E 'audit|kernel: audit' | cut -c1-170 | head -40

sec "dom0 CPU and session state"
xl vcpu-list Domain-0 | head -12
top -b -n 1 -o %CPU | sed -n 1,17p | cut -c1-150
echo "user@0.service: $(systemctl is-active user@0.service)"
echo "root .bashrc: $(wc -l < /root/.bashrc) lines"
grep -v -E '^\s*(#|$)' /root/.bashrc | head -15
