#!/bin/sh
# Runs in dom0: make sure nothing of the stopped CI arm still runs in the builder qube, then remove the builder's disposables.
S=work-qubesos
qvm-run -q -p -u root $S 'ps -eo pid,etime,args | grep -E "[p]ytest|[r]un-tests|[q]b |[q]rexec-client-vm" | cut -c1-150; pkill -9 -f "[p]ytest"; pkill -9 -f "[r]un-tests.sh"; sleep 1; echo "still: $(ps -eo args | grep -c -E "[p]ytest|[r]un-tests")"'
ps -eo pid,args | grep -E "[a]rms.sh|[r]un-final|[q]vm-run --pass-io" | cut -c1-120
sleep 3
for d in $(qvm-ls --raw-data --fields name,tags | grep "disp-created-by-$S" | cut -d'|' -f1); do
    echo "removing $d"; qvm-kill "$d" 2>/dev/null; qvm-remove -f "$d" 2>/dev/null
done
sleep 10
echo "left: $(qvm-ls --raw-data --fields name,tags | grep -c "disp-created-by-$S")"
xl list | grep -E 'disp' || echo "no disposables running"
