#!/usr/bin/env bash
# EXP-U33-ver: stage install media in a throwaway mgmt qube on perf3bm, then build the Windows qube.
set -euo pipefail
L=/srv/lanes/EXP-U33-ver
MED=/srv/lanes/EXP-U33/media
SSH="ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none perf3bm"
ts() { date -u +%FT%TZ; }
echo "$(ts) start provision on perf3bm"
$SSH 'mkdir -p /root/e2e/EXP-U33-ver; qvm-check e2e-u33v-mgmt >/dev/null 2>&1 || { qvm-create --class AppVM --template fedora-44-xfce --label gray e2e-u33v-mgmt && qvm-prefs e2e-u33v-mgmt netvm "" && qvm-volume extend e2e-u33v-mgmt:private 14GiB; }; qvm-start --skip-if-running e2e-u33v-mgmt; echo MGMT_UP'
for iso in win11-auto.iso auto-qwt-430.iso; do
  SZ=$(stat -c %s "$MED/$iso")
  RSZ=$($SSH "qvm-run -p e2e-u33v-mgmt 'stat -c %s /home/user/$iso 2>/dev/null || echo 0'" | tr -d '\r\n ')
  if [ "$RSZ" != "$SZ" ]; then
    echo "$(ts) uploading $iso ($SZ bytes)"
    $SSH "qvm-run -q --pass-io e2e-u33v-mgmt 'cat > /home/user/$iso'" < "$MED/$iso"
  fi
  RSZ=$($SSH "qvm-run -p e2e-u33v-mgmt 'stat -c %s /home/user/$iso'" | tr -d '\r\n ')
  echo "$(ts) staged $iso remote=$RSZ local=$SZ"
  [ "$RSZ" = "$SZ" ] || { echo "$(ts) SIZE MISMATCH $iso"; exit 1; }
done
scp -o BatchMode=yes -o ControlMaster=no -o ControlPath=none "$L/lab/remote_win_setup.sh" perf3bm:/root/e2e/EXP-U33-ver/remote_win_setup.sh
$SSH 'chmod +x /root/e2e/EXP-U33-ver/remote_win_setup.sh && /root/e2e/EXP-U33-ver/remote_win_setup.sh 2>&1 | tee -a /root/e2e/EXP-U33-ver/provision-remote.log'
echo "$(ts) provision.sh done"
