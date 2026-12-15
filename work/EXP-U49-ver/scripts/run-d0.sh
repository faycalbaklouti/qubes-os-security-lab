#!/bin/bash
set -euo pipefail
SCRIPT=${1:?local script}; LOG=${2:?local log}; shift 2
BASE=$(basename "$SCRIPT")
O="-o BatchMode=yes -o ControlMaster=no -o ControlPath=none -o ConnectTimeout=30"
scp -q $O "$SCRIPT" "aws3:/srv/e2e/u49v/run/$BASE"
ssh $O aws3 "/srv/e2e/u49v/bin/master-up.sh >/dev/null && ssh -F /srv/e2e/u49v/vm/mux/ssh_config -o ControlMaster=no -S /srv/e2e/u49v/vm/mux/dom0.cm dom0-master 'mkdir -p /root/exp-u49-ver/run /root/exp-u49-ver/logs' && /srv/e2e/u49v/bin/d0put /srv/e2e/u49v/run/$BASE /root/exp-u49-ver/run/$BASE && ssh -F /srv/e2e/u49v/vm/mux/ssh_config -o ControlMaster=no -S /srv/e2e/u49v/vm/mux/dom0.cm dom0-master 'chmod +x /root/exp-u49-ver/run/$BASE && /root/exp-u49-ver/run/$BASE $* </dev/null'" 2>&1 | tee "$LOG"
