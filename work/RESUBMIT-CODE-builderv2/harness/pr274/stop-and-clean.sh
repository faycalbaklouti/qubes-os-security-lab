#!/bin/sh
# Runs in dom0: stop the CI arm that started while a leftover disposable held the lab's memory, remove the builder's leftover disposables, and show what the build's copy-out left in the artifacts.
S=work-qubesos
pkill -f "[r]un-final.sh"
pkill -f "[a]rms.sh ci"
pkill -f "[q]vm-run --pass-io -u user $S"
qvm-run -q -u root $S 'pkill -f "[r]un-tests.sh"; pkill -f "[p]ytest-3"' 2>/dev/null
sleep 3
for d in $(qvm-ls --raw-data --fields name,tags | grep "disp-created-by-$S" | cut -d'|' -f1); do
    echo "removing $d"; qvm-kill "$d" 2>/dev/null; qvm-remove -f "$d" 2>/dev/null
done
sleep 5
echo "left: $(qvm-ls --raw-data --fields name,tags | grep -c "disp-created-by-$S")"
xl list | grep -E 'disp|firewall|work'
qvm-run -q -p -u user $S 'find ~/art/cache -maxdepth 5 -type d | head -20; du -sh ~/art/cache 2>/dev/null; find ~/art -name ".copy-out-*" | wc -l'
