#!/bin/bash
# cleanup-v3.sh: remove the throwaway qubes and the RPM copies of this run; logs and shots stay until copied
set -u
R=/root/e2e/RV3GD
sl(){ echo "$(date -u +%FT%TZ) RESUBMIT-V3-gui-daemon $*" >> /root/e2e/SWAP.log; }
qvm-shutdown --wait paste-source paste-target paste-template 2> /dev/null
for q in paste-source paste-target paste-template; do qvm-check -q "$q" 2> /dev/null && qvm-remove -f "$q"; done
left=$(qvm-ls --raw-list 2> /dev/null | grep -c -E '^paste-(source|target|template)$')
rm -rf $R/rpms $R/stock $R/agent
sl "NOTE END: throwaway qubes paste-template, paste-source, paste-target removed (left: $left); $R/rpms, stock and agent removed"
echo "qubes left: $left"; ls $R
