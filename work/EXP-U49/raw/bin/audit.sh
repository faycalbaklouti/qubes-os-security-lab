#!/bin/bash
K=${1:-u49}
case "${2:-arm}" in
arm)
  echo "## audit: $(auditctl -s 2>&1 | grep -E '^(enabled|lost)' | paste -sd' ') auditd=$(systemctl is-active auditd 2>&1) journald-audit=$(systemctl is-active systemd-journald-audit.socket 2>&1)"
  auditctl -D -k ${K}dev >/dev/null 2>&1; auditctl -D -k ${K}exec >/dev/null 2>&1
  for b in /usr/sbin/lvm /usr/sbin/blkid /usr/sbin/mdadm /usr/sbin/btrfs /usr/sbin/zpool /usr/sbin/zfs /usr/sbin/zed /usr/lib/udev/zvol_id /usr/lib/udev/zvol_is_qubes_volume /usr/sbin/dmsetup /usr/sbin/cryptsetup; do
    [ -e "$b" ] && auditctl -w "$b" -p x -k ${K}exec
  done
  for d in /dev/zd*; do [ -b "$d" ] && auditctl -w "$d" -p rw -k ${K}dev; done
  echo "watches: $(auditctl -l | grep -c "${K}dev") devices, $(auditctl -l | grep -c "${K}exec") binaries"
  date -u +%FT%TZ > /root/exp-u49/audit-armed-at-$K
  date '+%F %T' > /root/exp-u49/audit-armed-local-$K
  ;;
report)
  since=$(cat /root/exp-u49/audit-armed-local-$K 2>/dev/null)
  echo "## audit records since $(cat /root/exp-u49/audit-armed-at-$K 2>/dev/null) (keys ${K}dev, ${K}exec)"
  journalctl --since="${since:-today}" _TRANSPORT=audit --no-pager -o cat 2>/dev/null > /root/exp-u49/audit-raw-$K.txt
  grep -E "key=\"${K}(dev|exec)\"" /root/exp-u49/audit-raw-$K.txt > /root/exp-u49/audit-hits-$K.txt
  echo "records: $(wc -l < /root/exp-u49/audit-hits-$K.txt)"
  echo "# processes that opened a watched zvol"
  grep "key=\"${K}dev\"" /root/exp-u49/audit-hits-$K.txt | grep -oE 'comm="[^"]*" exe="[^"]*"' | sort | uniq -c
  echo "# watched binaries executed"
  grep "key=\"${K}exec\"" /root/exp-u49/audit-hits-$K.txt | grep -oE 'comm="[^"]*" exe="[^"]*"' | sort | uniq -c
  ;;
esac
