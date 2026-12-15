#!/bin/bash
# all.sh NAME: scenario + normal-use checks on the installed qubes-manager
set -u
D=/root/e2e/K3; P=$1
[ "${2:-}" = regonly ] || $D/phase.sh $P
echo "===== normal-use checks '$P' with $(rpm -q qubes-manager)" | tee -a $D/run.log
W=/tmp/k3e2e; mkdir -p $W/reg-$P; cp $D/fwreg.py $W/; chown -R user: $W
(cd /tmp && timeout 240 runuser -u user -- env DISPLAY=:0 XAUTHORITY=$D/xauth \
    XDG_RUNTIME_DIR=/run/user/1000 python3 $W/fwreg.py $W/reg-$P e2e-k3-fw 2>&1 \
    | grep -v -i "qt.qpa\|propagateSizeHints" | tee -a $D/run.log)
$D/k3.sh fw "after normal-use checks '$P'"
echo "===== done '$P'" | tee -a $D/run.log
