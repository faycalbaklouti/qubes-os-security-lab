#!/bin/bash
## usage (dom0): run-all.sh  -- all arms of the Whonix/whonix-firewall#22 live run in order
set -u
S=/root/kit-rv3wfw/src
bash $S/arm.sh 1-stock $S/debs/stock.deb
bash $S/iplist.sh 1b-stock-iplist
bash $S/arm.sh 2-fix $S/debs/fix.deb
bash $S/timesync.sh 2-fix
bash $S/iplist.sh 2b-fix-iplist
bash $S/arm.sh 3-stock-again $S/debs/stock.deb
echo RUNALL_DONE
