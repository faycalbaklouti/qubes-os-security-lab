#!/bin/bash
# After the R4.3 A/B: compare the behaviour checks of the arms, copy the results to the lane dir (qubes.xml copies only as
# hashes, as for the R4.4 lab), then shut the lab down.
set -u
E=/srv/e2e/REV-1046-BEN-20261218
A=/srv/qubes-lab/runs/completion-20261212/REV-1046-BEN-20261218
C="ssh -F $E/r43/vm/mux/ssh_config dom0"
$C 'set -u
cd /root/rev1046/results
systemctl is-active rev1046-ab
ls done-ab done-ab-n116
python3 ../xml-canon.py checks-stock-a/qubes.xml checks-pr-a/qubes.xml checks-stock-b/qubes.xml checks-pr-b/qubes.xml > xml-canon.txt
python3 ../xml-canon.py checks-stock-a-n116/qubes.xml checks-pr-a-n116/qubes.xml checks-stock-b-n116/qubes.xml checks-pr-b-n116/qubes.xml > xml-canon-n116.txt
cat xml-canon.txt xml-canon-n116.txt
for f in qvm-ls.txt lookups.txt; do
    for s in pr-a stock-b pr-b; do cmp checks-stock-a/$f checks-$s/$f && echo "same $f stock-a $s"; done
    for s in pr-a-n116 stock-b-n116 pr-b-n116; do cmp checks-stock-a-n116/$f checks-$s/$f && echo "same $f stock-a-n116 $s"; done
done
grep -h -c "hello from vault" checks-*/start-stop.txt | tr "\n" " "; echo
grep -h "state after shutdown" checks-*/start-stop.txt | sort | uniq -c
grep -h -E "tracebacks|restored|failed|RESTORE" session-*.log
cat remove-*.log
journalctl -b -u qubesd --no-pager > qubesd-journal-boot.txt
journalctl -b -u qubes-vm@sys-firewall --no-pager > sys-firewall-boot.txt
tar czf /root/r43-results.tgz --exclude="checks-*/qubes.xml" -C /root/rev1046 results ORIG_RPM BASE_QUBES LAST_QUBE
ls -la /root/r43-results.tgz'
mkdir -p $A/results/lab-r43
scp -q -F $E/r43/vm/mux/ssh_config dom0:/root/r43-results.tgz $A/results/r43-results.tgz
tar xzf $A/results/r43-results.tgz -C $A/results/lab-r43 --strip-components=1 results
cp $E/r43/hostload.log $A/results/lab-r43/hostload-aws.log
cp $E/r43/vm/install.info $A/results/lab-r43/install.info
ls $A/results/lab-r43 | wc -l
$C 'qvm-shutdown --all --wait; systemctl poweroff' || true
for i in $(seq 90); do ps -eo args | grep "[q]emu-system" | grep -q -- "-name qubes-r43 " || break; sleep 2; done
if ps -eo args | grep "[q]emu-system" | grep -q -- "-name qubes-r43 "; then echo "R43 QEMU STILL RUNNING"; exit 1; fi
echo "R43 QEMU EXITED"
