#!/bin/bash
# stop the updater when whonix-gateway-18 has been updated and shut down again
LOG=/root/completion-20261212/EXP-U15-ver/watch-update.log
while qvm-check -q --running whonix-gateway-18 2>/dev/null; do sleep 5; done
echo "$(date -u +%FT%TZ) whonix-gateway-18 is halted; stopping the updater before the workstation template" >> $LOG
systemctl stop u15-vmupdate
sleep 3
if qvm-check -q --running whonix-workstation-18 2>/dev/null; then
  qvm-run --no-gui -p -u root whonix-workstation-18 'pgrep -a "apt|dpkg" | head -5' < /dev/null >> $LOG 2>&1
  qvm-shutdown --wait whonix-workstation-18 < /dev/null >> $LOG 2>&1
  echo "$(date -u +%FT%TZ) whonix-workstation-18 shut down" >> $LOG
fi
echo "$(date -u +%FT%TZ) WATCH_DONE" >> $LOG
