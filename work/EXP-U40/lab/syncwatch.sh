#!/bin/bash
D=/root/completion-20261212/EXP-U40
end=$(( $(date +%s) + 7200 ))
while [ "$(date +%s)" -lt "$end" ]; do
  for p in $(pgrep -f '/usr/bin/qvm-sync-appmenus'); do
    vmname=$(tr '\0' '\n' < /proc/$p/environ 2>/dev/null | sed -n 's/^QREXEC_REMOTE_DOMAIN=//p')
    age=$(ps -o etimes= -p $p 2>/dev/null | tr -d ' ')
    case "$vmname" in
      fedora-44-xfce|debian-13-xfce|debian-13|debian-13-minimal|fedora-44-minimal|fedora-44-gnome|debian-12-xfce)
        if [ -n "$age" ] && [ "$age" -gt 60 ]; then
          kill "$p" && echo "== labnote $(date -u +%FT%TZ): stopped dom0 qvm-sync-appmenus pid $p for $vmname after ${age}s (icon sync of a base template, not needed for tests)" >> $D/labfix.log
        fi ;;
    esac
  done
  sleep 15
done
