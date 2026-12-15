#!/bin/bash
# gui.sh setup | wizard | close  (root in the r8867 lab dom0)
D=/root/test-8867
X="env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
ts() { date -u +%FT%T.%3NZ; }
case "$1" in
setup)
  # Lab-only: log the dom0 user into XFCE on the VGA display (autologin), so the
  # backup wizard runs in a real session. Reverted by 'unsetup'; the lab is deleted afterwards.
  echo "$(ts) setup host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  grep -v '^#' /etc/pam.d/lightdm-autologin | grep -v '^$' | head -12
  ls /usr/share/xsessions/
  getent group autologin >/dev/null || groupadd -r autologin
  gpasswd -a user autologin >/dev/null
  mkdir -p /etc/lightdm/lightdm.conf.d
  printf '[Seat:*]\nautologin-user=user\nautologin-user-timeout=0\nautologin-session=xfce\n' > /etc/lightdm/lightdm.conf.d/99-r8867-autologin.conf
  systemctl restart lightdm
  for i in $(seq 1 60); do loginctl list-sessions --no-legend | grep -q ' user .*seat0' && break; sleep 3; done
  loginctl list-sessions --no-legend
  sleep 25
  runuser -u user -- $X xset s off -dpms; pkill -u user -f xfce4-screensaver; true
  echo "$(ts) setup done"
  ;;
wizard)
  # Open Qubes Backup with a saved profile (dom0 selected, destination dom0:/var/tmp/r8867-bk, passphrase),
  # then press Next twice to reach the summary page, which calls admin.backup.Info.
  echo "$(ts) wizard ARM=$2 $(rpm -q qubes-core-dom0) $(rpm -q qubes-manager)"
  install -d -o user -m 755 /var/tmp/r8867-bk
  runuser -u user -- python3 -c 'import yaml; yaml.safe_dump({"include": ["dom0"], "destination_vm": "dom0", "destination_path": "/var/tmp/r8867-bk", "passphrase_text": "qubes8867", "compression": True}, open("/etc/qubes/backup/qubes-manager-backup.conf", "w"))'
  ls -la /etc/qubes/backup/
  runuser -u user -- $X xset s off -dpms; pkill -u user -f xfce4-screensaver; true
  runuser -u user -- $X setsid qubes-backup > /var/tmp/r8867-qubes-backup-$2.log 2>&1 < /dev/null &
  W=$($X timeout 120 xdotool search --sync --onlyvisible --name 'Qubes Backup' | head -1)
  echo "$(ts) window $W: $($X xdotool getwindowname $W)"
  sleep 8
  $X xdotool windowactivate --sync $W; sleep 2
  echo "$(ts) key alt+n (page 1 -> 2)"; $X xdotool key --clearmodifiers alt+n; sleep 6
  echo "$(ts) key alt+n (page 2 -> summary)"; $X xdotool key --clearmodifiers alt+n; sleep 20
  echo "$(ts) ready for screenshot"
  ;;
close)
  pkill -u user -f qubes-backup; sleep 2
  rm -f /etc/qubes/backup/qubes-manager-backup.conf /etc/qubes/backup/qubes-manager-backup-tmp.conf
  ls -la /etc/qubes/backup/
  echo "--- wizard log:"; cat /var/tmp/r8867-qubes-backup-$2.log 2>/dev/null | tail -20
  ;;
unsetup)
  rm -f /etc/lightdm/lightdm.conf.d/99-r8867-autologin.conf; gpasswd -d user autologin >/dev/null; echo unsetup done
  ;;
esac
