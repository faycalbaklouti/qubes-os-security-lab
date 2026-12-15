#!/bin/bash
cd /root/e2e/w2d
. ./common.sh
S="bash $W/30-lab.sh"
FIX=$W/rpms/qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch.rpm
rm -f $L/30-info-b.done
{
    flock 9
    swap_to $FIX "rebuilt from the revision of core-admin#1030, backup summary step again"
    run sha256sum $PY/backup.py
    $S fixture with-immutable
    $S info B
    swap_to $STOCK "stock again"
    run sha256sum $PY/backup.py
    run rpm -V qubes-core-dom0
    $S cleanup
} 9> /root/e2e/LOCK > $L/30-B-1-info-again.log 2>&1
touch $L/30-info-b.done
