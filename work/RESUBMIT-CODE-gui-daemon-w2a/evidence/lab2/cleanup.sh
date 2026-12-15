#!/bin/bash
set -u
R=/root/e2e/GDW2A
sl(){ echo "$(date -u +%FT%TZ) RESUBMIT-CODE-gui-daemon-w2a $*" >> /root/e2e/SWAP.log; }
qvm-shutdown --wait gdw2a-src gdw2a-dst gdw2a-tpl 2> /dev/null
for q in gdw2a-src gdw2a-dst gdw2a-tpl; do qvm-check -q "$q" 2> /dev/null && qvm-remove -f "$q"; done
left=$(qvm-ls --raw-list 2> /dev/null | grep -c '^gdw2a-')
rm -rf $R/rpms $R/stock $R/agent
sl "NOTE END: throwaway qubes gdw2a-tpl, gdw2a-src, gdw2a-dst removed (left: $left); $R/rpms, stock and agent removed; logs and screenshots kept in $R until copied"
echo "qubes left: $left"; ls $R
