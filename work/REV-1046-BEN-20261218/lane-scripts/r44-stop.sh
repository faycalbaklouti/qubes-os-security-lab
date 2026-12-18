#!/bin/bash
set -u
E=/srv/e2e/REV-1046-BEN-20261218
A=/srv/qubes-lab/runs/completion-20261212/REV-1046-BEN-20261218
C="ssh -F $E/r44/vm/mux/ssh_config dom0"
mkdir -p $A/results/lab-r44-load
$C 'cd /root/rev1046-load && sha256sum store-*.xml > results/stores.sha256 && tar czf /root/r44-load-results.tgz results' && scp -q -F $E/r44/vm/mux/ssh_config dom0:/root/r44-load-results.tgz $A/results/ && tar xzf $A/results/r44-load-results.tgz -C $A/results/lab-r44-load --strip-components=1 && cp $E/r44/hostload.log $A/results/lab-r44-load/hostload-aws.log
ls $A/results/lab-r44-load | wc -l
$C 'qvm-shutdown --all --wait --timeout 120; xl list | tail -n +2 | wc -l; systemctl poweroff' || true
for i in $(seq 60); do kill -0 $(cat $E/r44/vm/qemu.pid) 2>/dev/null || break; sleep 2; done
if kill -0 $(cat $E/r44/vm/qemu.pid) 2>/dev/null; then echo "R44 QEMU STILL RUNNING"; else echo "R44 QEMU EXITED"; fi
