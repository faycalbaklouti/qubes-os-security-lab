echo "## audit status: $(auditctl -s 2>&1 | grep -E '^(enabled|backlog_limit|lost)' | paste -sd' ')  journald-audit: $(systemctl is-active systemd-journald-audit.socket 2>&1) auditd: $(systemctl is-active auditd 2>&1)"
auditctl -D -k u25exec >/dev/null 2>&1
auditctl -D -k u25dev >/dev/null 2>&1
for b in /usr/sbin/lvm /usr/sbin/blkid /usr/sbin/mdadm /usr/sbin/btrfs /usr/bin/os-prober /usr/sbin/grub2-probe /usr/bin/grub2-probe /usr/sbin/dmsetup /usr/sbin/cryptsetup /usr/bin/udisksctl; do
  [ -e "$b" ] && auditctl -w "$b" -p x -k u25exec
done
for d in ${DEVS:-}; do
  [ -e "$d" ] && auditctl -w "$(readlink -f "$d")" -p rw -k u25dev && echo "watching $d -> $(readlink -f "$d")"
done
auditctl -l | grep -E 'u25' 
date -u +%FT%TZ > /root/u25/audit-armed-at
