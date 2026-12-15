#!/bin/bash
set -eu
LANE_DIR=/srv/lanes/RESUBMIT-CODE-mgmt-salt
R=/root/e2e/RESUBMIT-CODE-mgmt-salt
H=perf2bm
SSH="ssh -o BatchMode=yes -o ConnectTimeout=20"
for f in $LANE_DIR/e2e/*.sh; do bash -n "$f"; done
python3 -m py_compile $LANE_DIR/e2e/twice.py $LANE_DIR/e2e/prestart.py $LANE_DIR/e2e/probe.py
rm -rf $LANE_DIR/e2e/__pycache__
[ "$($SSH $H cat /proc/sys/kernel/random/boot_id)" = "2b9452b8-8c8e-474c-81a2-e988c10e27da" ]
$SSH $H "mkdir -p $R/rpms/stock $R/logs $R/vmrpms $R/.new/rpms && rm -f $R/.new/*.sh $R/.new/*.py $R/.new/rpms/*"
scp -q -o BatchMode=yes $LANE_DIR/build/vmrpms/*.rpm $H:$R/vmrpms/
scp -q -o BatchMode=yes $LANE_DIR/e2e/* $H:$R/.new/
scp -q -o BatchMode=yes $LANE_DIR/build/out/rpms/*.rpm $H:$R/.new/rpms/
scp -q -o BatchMode=yes $LANE_DIR/build/stock/current.rpm $H:$R/rpms/stock/.new.rpm
scp -q -o BatchMode=yes $LANE_DIR/scripts/install-new.sh $H:$R/.new/install-new.sh
$SSH $H "bash $R/.new/install-new.sh"
$SSH $H "cd $R && sha256sum rpms/*.rpm rpms/stock/*.rpm && sha256sum *.sh *.py qubes.SaltLinuxVM | sha256sum"
(cd $LANE_DIR/e2e && sha256sum *.sh *.py qubes.SaltLinuxVM | sha256sum)
echo PUSH_DONE
