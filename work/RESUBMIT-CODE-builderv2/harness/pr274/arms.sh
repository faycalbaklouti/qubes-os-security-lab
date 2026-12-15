#!/bin/sh
# dom0 driver for the PR 274 revision runs in this lab; $1 = unit|e2e|regress|ci|build, $2 = trees (optional)
L=/root/completion-20261212/RESUBMIT-CODE-builderv2
S=work-qubesos
echo "=== [$1 $2] dom0 boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0 xen | tr '\n' ' ')$(date -u +%FT%TZ)"
qvm-start -q --skip-if-running $S
for f in $(for t in $2; do echo "qb-$t.tgz"; done) g-lib.sh "g-$1.sh" regress.py step2.py builder.yml; do
    if [ -f "$L/$f" ]; then qvm-run -q --pass-io -u user $S "cat > /home/user/$f.part && mv /home/user/$f.part /home/user/$f" < "$L/$f"; fi
done
qvm-run --pass-io -u user $S "TREES='$2' bash /home/user/g-$1.sh"
echo "=== [$1] end $(date -u +%FT%TZ); disposables created by $S still present: $(qvm-ls --raw-data --fields name,tags | grep -c disp-created-by-$S)"
