#!/bin/bash
set -u
LANE=$1
NOTE=$2
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
HOST=${LANE_HOST:-$(bash /home/user/sec/ledger/lane_host.sh "$LANE")}
while true; do
  state=$(ssh -n "${SSHO[@]}" "$HOST" "d=/srv/lanes/$LANE; drv=no; for p in \$(pgrep -x python3); do tr '\\0' ' ' < /proc/\$p/cmdline 2>/dev/null | grep -q \"run_lane_rpc.py $LANE \" && drv=yes; done; echo \$drv \$(cat \$d/lane.conf 2>/dev/null | cut -d' ' -f1-2)" 2>/dev/null)
  set -- $state
  if [ "${1:-}" = no ] && [ -n "${2:-}" ]; then
    ssh -n "${SSHO[@]}" aws "f=/srv/qubes-lab/runs/completion-20261212/$LANE/STATUS; [ -f \$f ] && echo 'working: resumed by the orchestrator' > \$f" 2>/dev/null
    out=$(LANE_HOST="$HOST" bash /home/user/sec/ledger/remote_resume.sh "$LANE" "$2" "${3:-max}" "$NOTE" 2>&1 | tail -n 1)
    echo "RESUMED-WHEN-IDLE $LANE ($HOST): $out"
    exit 0
  fi
  sleep 60
done
