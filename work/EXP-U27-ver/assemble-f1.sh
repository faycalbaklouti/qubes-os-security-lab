#!/bin/bash
# EXP-U27-ver: assemble the finding-01 proof folder from the collected run data (lane dir on aws)
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; P=$V/finding-01/proof
F=$V/raw/aws3-final2; O=$V/raw/aws3
rm -rf $P; mkdir -p $P/runs $P/checks/first-form $P/patch/first-form $P/tools/first-runs $P/tools/extra-run $P/tools/final-run $P/logs
cpr() { cp -r $V/raw/$1 $P/runs/$2; }
cpr aws3/out/f1-s3-stock-1 baseline-stock-labA
cpr e2e1/out/f1-s3-final final-patched-labB
cpr e2e1/out/f1-s3-reverted2 final-reverted-stock-labB
cpr e2e1/out/f1-s3-patched2 patched-labB
cpr e2e1/out/f1-s3-patched patched-first-run-labB
cpr e2e1/out/f1-s3-patched3 patched-long-rule-list-labB
cpr e2e1/out/f1-s3-reverted reverted-stock-labB
cpr e2e1/out/f1-plain-patched2 plain-patched-labB
cpr e2e1/out/f1-plain-reverted plain-stock-labB
cd $V && for r in $P/runs/*; do python3 analyze-f1.py $r > /dev/null; done
python3 verify-run.py $(ls -d $P/runs/*labB) > /dev/null
B=$P/runs/baseline-stock-labA
rm -f $B/upstream.pcap $B/upstream.pcap.sha256
echo "baseline-stock-labA: the capture file could not be copied out of the upstream qube before this lab was removed (the copy made after the resume was empty). tcpdump in the qube counted $(cat $B/pcap-packets.txt) packets; arrivals.log has $(grep -c -e ' udp ' -e ' tcpsyn ' $B/arrivals.log) decoded packets." > $B/pcap-check.txt
find $P/runs -type f -size 0 -name "*.err" -delete; for f in $P/runs/*/*.raw; do mv "$f" "$f.txt"; done
# checks: the final form of the commit; checks/first-form: the same logs for its first form
cp $F/build/logs/build.log $F/build/logs/cmp-rpm.txt $F/build/logs/real-save-check.log $F/build/logs/backport-check.log $P/checks/
cp $F/build/rpmbuild/rpmbuild.log $P/checks/rpmbuild.log; cp $F/build/rpmbuild/SPECS/core-dom0.spec $P/checks/core-dom0.spec
cp $V/logs/lint-f1.log $P/checks/lint.log; cp $V/lint-f1.sh $P/checks/
cp $F/build/real-save-check.py $F/build-f1.sh $F/apply-f1.py $F/rebuild-f1.sh $F/scripts/cmp-rpm.sh $F/scripts/run-real-check.sh $F/scripts/backport-check.sh $P/checks/
( cd $F/build && sha256sum rpmbuild/RPMS/noarch/*.rpm stock/*.rpm ) > $P/checks/packages.sha256
cp $O/build/logs/build.log $O/build/logs/cmp-rpm.txt $O/build/logs/real-save-check.log $O/apply-f1.py $P/checks/first-form/
( cd $O/build && sha256sum rpmbuild/RPMS/noarch/*.rpm ) > $P/checks/first-form/packages.sha256
cp $V/finding-01/patch/*.patch $P/patch/
cp $V/finding-01/patch-first-form/*.patch $P/patch/first-form/
T6=$V/raw/e2e1
cp $T6/tools/probe.py $T6/tools/sniff.py $T6/tools/stamp.py $T6/tools/tick.py $T6/tools/clocks.py $T6/tools/qdbwatch.py $T6/tools/nftwatch.py $T6/tools/fwlistwatch.sh $T6/tools/lib.sh $T6/tools/call.sh $P/tools/
cp $T6/f1-run.sh $T6/f1-plain.sh $T6/push-tools.sh $T6/scripts/arm.sh $T6/scripts/swap.sh $T6/scripts/reboot-bringup.sh $T6/scripts/hvc1-wait.py $T6/scripts/refetch.sh $T6/scripts/create.sh $P/tools/
cp $V/analyze-f1.py $V/verify-run.py $V/f1-table.py $V/f1-fill.py $V/rate.py $P/tools/
cp $O/tools/qdbwatch.sh $O/tools/nftwatch.sh $T6/tools-v1/lib.sh $T6/tools-v1/fwlistwatch.sh $P/tools/first-runs/ 2>/dev/null
cp $T6/tools3/lib3.sh $T6/tools3/call3.sh $T6/f1-run2.sh $T6/scripts/chain5.sh $P/tools/extra-run/ 2>/dev/null
cp $T6/tools6/lib4.sh $T6/tools6/call4.sh $T6/tools6/vcpu-snap.sh $T6/f1-run3.sh $T6/scripts/swap2.sh $T6/scripts/chain8.sh $T6/scripts/chain9.sh $P/tools/final-run/ 2>/dev/null
cp $T6/logs/arm-final.log $P/logs/arm-final-patched.log; cp $T6/logs/arm-reverted2.log $P/logs/arm-final-reverted.log
cp $T6/logs/arm-patched.log $P/logs/arm-patched-first-run.log; cp $T6/logs/arm-patched2.log $P/logs/arm-patched.log
cp $T6/logs/arm-reverted.log $P/logs/arm-reverted.log; cp $T6/logs/arm-patched3.log $P/logs/arm-patched-long-rule-list.log
cp $T6/logs/boot-lab.log $P/logs/boot-labB.log; cp $O/logs/boot-lab.log $P/logs/boot-labA.log
cp $V/logs/repo-compare.log $V/logs/repo-freshness.log $V/logs/source-identity.log $V/logs/labB-after-resume-host-cpu.txt $V/logs/firewall-timer-identity.txt $P/logs/
( cd $P/runs && python3 $V/rate.py $(ls -d *lab[AB] | grep -v plain) > $P/logs/send-rate.txt )
grep -E "swap to|before: qubes|after: qubes|digests|rpm -V|lines of the fix" $P/logs/arm-final-patched.log $P/logs/arm-final-reverted.log $P/logs/arm-patched.log $P/logs/arm-patched-first-run.log $P/logs/arm-reverted.log $P/logs/arm-patched-long-rule-list.log | grep -v "reboot dom0" | sed "s#$P/logs/##" | cut -c1-260 > $P/logs/package-swaps.txt
( cd $V && python3 f1-fill.py $V/finding-01/README.template.md $P/runs $P/README.md RESIDUAL=$V/finding-01/residual-readme.md )
# traces.md: the folds meant for the PR text; traces-all.md: every log of the runs as well
blk() { # outfile title file...
  local T=$1 title=$2; shift 2
  printf '<details><summary>%s</summary>\n\n' "$title" >> $T
  for f in "$@"; do [ -f "$f" ] || continue; printf '%s\n\n%s\n' "$(echo $f | sed "s#$P/##")" '~~~text' >> $T; cut -c1-400 $f >> $T; printf '%s\n\n' '~~~' >> $T; done
  printf '</details>\n\n' >> $T
}
T=$P/traces.md; A=$P/traces-all.md; : > $T; : > $A
r=$P/runs
blk $T "Before: stock qubes-core-dom0 4.3.53-1" $r/baseline-stock-labA/summary.txt $r/baseline-stock-labA/tick.log $r/baseline-stock-labA/fwlistwatch.log $r/baseline-stock-labA/qdbwatch.log
blk $T "After: qubes-core-dom0 4.3.53-3.u27v (v4.3.53 plus the commit)" $r/final-patched-labB/summary.txt $r/final-patched-labB/tick.log $r/final-patched-labB/fwlistwatch.log $r/final-patched-labB/qdbwatch.log
blk $T "Reverted: stock 4.3.53-1 installed again" $r/final-reverted-stock-labB/summary.txt $r/final-reverted-stock-labB/tick.log $r/final-reverted-stock-labB/fwlistwatch.log $r/final-reverted-stock-labB/qdbwatch.log
blk $T "Must keep working (first form of the commit): no suspend; a client with 82 rules" $r/plain-patched-labB/summary.txt $r/patched-long-rule-list-labB/big-rules.txt $r/patched-long-rule-list-labB/states-after-resume.txt $r/patched-long-rule-list-labB/summary.txt
blk $T "Unit tests on main, v4.3.53 and #999's head; real-object check; black and pylint" $P/checks/build.log $P/checks/real-save-check.log $P/checks/lint.log
blk $T "Package swaps (hashes, rpm -K, rpm -V)" $P/logs/package-swaps.txt
for d in $r/*; do
  blk $A "$(basename $d)" $d/summary.txt $d/L0.log $d/events.log $d/tick.log $d/fwlistwatch.log $d/qdbwatch.log $d/nftwatch.log $d/pcap-check.txt $d/workaround.txt $d/big-rules.txt $d/diag-before-suspend.txt $d/diag-after-resume.txt $d/diag-resume-plus-100.txt $d/cgroups.txt
done
blk $A "Unit tests, real-object check, lint, package comparison" $P/checks/build.log $P/checks/real-save-check.log $P/checks/lint.log $P/checks/cmp-rpm.txt
sed -i -e 's#/root/completion-20261212/EXP-U27-ver#/root/u27v#g' -e 's#/srv/e2e/runs/EXP-U27-ver#/srv/u27v#g' -e 's#/srv/qubes-lab/runs/EXP-U27-ver#/srv/u27v#g' -e 's#EXP-U27-ver#u27v#g' $T
du -sh $P | cut -f1; find $P -type f | wc -l; ls $P/runs | tr '\n' ' '; echo; wc -c $T $A $P/README.md | head -n 3; cat $P/runs/*/pcap-check.txt | grep -c "RECORDS AGREE"; grep -c "EXP-U27" $T $P/README.md
