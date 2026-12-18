#!/bin/sh
cd /srv/lanes/DOCS-PROOFS-08-A2
sh checks/all.sh > checks/checkall-final.txt 2>&1
echo "FINAL-SWEEP-DONE pages=$(grep -c '^####' checks/checkall-final.txt) guard_ok=$(grep -c '^guard: 0 problem' checks/checkall-final.txt) render_err=$(grep -E '^[0-9]+ errors' checks/checkall-final.txt | grep -vc '^0 errors') bad_tables=$(grep -c '^BAD' checks/checkall-final.txt)"
