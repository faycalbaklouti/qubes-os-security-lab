#!/bin/bash
set -euo pipefail
SCRIPT=${1:?local script path}
LOG=${2:?local log path}
shift 2 || true
BASE=$(basename "$SCRIPT")
SOPTS="-o BatchMode=yes -o ControlMaster=no -o ControlPath=none -o ConnectTimeout=20"
scp $SOPTS "$SCRIPT" "e2e1:/srv/e2e/u49/run/$BASE" >/dev/null
ssh $SOPTS e2e1 "/srv/e2e/u49/bin/master-up.sh >/dev/null && /srv/e2e/u49/bin/d0put /srv/e2e/u49/run/$BASE /root/exp-u49/run/$BASE && ssh -F /srv/e2e/u49/vm/mux/ssh_config dom0-master 'mkdir -p /root/exp-u49/run && chmod +x /root/exp-u49/run/$BASE && /root/exp-u49/run/$BASE $* </dev/null'" 2>&1 | tee "$LOG"
