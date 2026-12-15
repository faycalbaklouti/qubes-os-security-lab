#!/bin/bash
# EXP-U27-ver: assemble the finding-02 proof folder from the collected run data (lane dir on aws)
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; P=$V/finding-02/proof
rm -rf $P; mkdir -p $P/runs $P/runs-second-lab $P/patch $P/files $P/tools $P/logs
cp -r $V/raw/e2e1/out2/f2-* $P/runs/
cp -r $V/raw/aws4-u27w/out2/f2-* $P/runs-second-lab/
for d in $P/runs/* $P/runs-second-lab/*; do
  for f in $d/*.raw; do [ -f "$f" ] && mv "$f" "$f.txt"; done
  find $d -type f -size 0 -name "*.err" -delete
done
( cd $V && python3 verify-run.py $P/runs/* $P/runs-second-lab/* > $P/logs/pcap-checks.txt )
cp $V/f2/patch-final/*.patch $P/patch/
cp -r $V/f2/stock $V/f2/final $V/f2/reviewed $V/f2/requires $P/files/
mkdir -p $P/files/alternative-patches; cp $V/f2/patch/*.patch $P/files/alternative-patches/stricter-check.patch; cp /srv/qubes-lab/runs/completion-20261212/EXP-U27/finding-02/patch/0001-*.patch $P/files/alternative-patches/requires.patch 2>/dev/null
( cd $P/files && sha256sum */* > sha256sums.txt )
T=$V/raw/e2e1/tools
cp $T/sitecustomize.py $T/probe.py $T/sniff.py $T/stamp.py $T/fwstate.sh $T/killfw.sh $T/tplstate.sh $T/lib.sh $T/lib2.sh $T/call.sh $P/tools/
cp $V/raw/e2e1/f2-seq.sh $V/raw/e2e1/f2-seq2.sh $V/raw/e2e1/f2-seq3.sh $V/raw/e2e1/f2-seq4.sh $P/tools/
cp $V/analyze-f2.py $V/analyze-phases.py $V/f2-table.py $V/f2-readme-tables.py $V/f2-fill.py $V/verify-run.py $P/tools/
cp $V/raw/e2e1/logs/f2-seq.log $P/logs/f2-seq-labB.log
cp $V/raw/aws4-u27w/logs/f2-seq.log $P/logs/f2-seq-labC.log 2>/dev/null
cp $V/raw/aws3/build/logs/f2-install-form.log $V/raw/aws3/build/logs/agent-rpm-files.log $P/logs/ 2>/dev/null
cp $V/logs/repo-compare.log $V/logs/repo-freshness.log $V/logs/source-identity.log $P/logs/
cp $V/logs/firewall-start-order.txt $V/logs/f2-final-branch.log $V/logs/f2-branches.log $P/logs/ 2>/dev/null
( cd $P && { echo "# Every run, one line each"; echo; echo "Lab B:"; echo; python3 tools/f2-table.py runs/*; echo; echo "Second lab instance (lab C), stock files only:"; echo; python3 tools/f2-table.py runs-second-lab/*; } > all-runs.md )
( cd $P && python3 tools/f2-readme-tables.py runs runs-second-lab --variants=stock,final,reverted2 > $V/finding-02/tables.md )
( cd $P && { echo '# The two alternatives that were tested and are not proposed'; echo; echo 'Files: `reviewed` = stricter check (do not forward while the service is enabled for the qube but not active), `requires` = `Requires=qubes-firewall.service` in `qubes-network.service`, `reverted` = stock files written back after both. Stock runs are repeated here for comparison.'; echo; python3 tools/f2-readme-tables.py runs --variants=stock,reviewed,requires,reverted; } > alternatives.md )
( cd $P && python3 tools/f2-fill.py $V/finding-02/head.md $V/finding-02/tail.md $V/finding-02/tables.md runs README.md )
# traces.md: the folds meant for the PR text; traces-all.md: every state dump as well
blk() { # outfile title file...
  local T=$1 title=$2; shift 2
  printf '<details><summary>%s</summary>\n\n' "$title" >> $T
  for f in "$@"; do [ -f "$f" ] || continue; printf '%s\n\n%s\n' "$(echo $f | sed "s#$P/##")" '~~~text' >> $T; cut -c1-330 $f >> $T; printf '%s\n\n' '~~~' >> $T; done
  printf '</details>\n\n' >> $T
}
r=$P/runs
grep -E "install variant|^[0-9a-f]{64} |rpm -V|template (start|shutdown)|^start " $P/logs/f2-seq-labB.log | cut -c1-200 > $P/logs/installs.txt
for q in f2-final-once f2-stock-once; do grep -E "network-proxy-setup|qubes-network.service|qubes-firewall.service" $r/$q/fw-state-plus20.txt | cut -c1-200 > $r/$q/journal-services.txt; done
A=$P/traces-all.md; T=$P/traces.md; : > $A; : > $T
blk $T "Before: stock files, qubes-firewall fails on every start" $r/f2-stock-always-1/phases.txt $r/f2-stock-always-1/fw-state-plus40.txt
blk $T "After: the changed files, same failure (two runs)" $r/f2-final-always/phases.txt $r/f2-final-always/fw-state-plus40.txt $r/f2-final-always-2/phases.txt
blk $T "Reverted: stock files again, same failure" $r/f2-reverted2-always/phases.txt $r/f2-reverted2-always/fw-state-plus40.txt
blk $T "Only the first start fails: stock files, then the changed files" $r/f2-stock-once/phases.txt $r/f2-stock-once/journal-services.txt $r/f2-final-once/phases.txt $r/f2-final-once/journal-services.txt
blk $T "Must keep working, changed files: normal boot; stop, start, restart, reload, crash, rule change; service turned off; restart of qubes-network" $r/f2-final-none/phases.txt $r/f2-final-mkw/phases.txt $r/f2-final-disabled/phases.txt $r/f2-final-netrestart/phases.txt $r/f2-final-netrestart/restart-network.txt
blk $T "The same steps with the stock files" $r/f2-stock-none/phases.txt $r/f2-stock-mkw/phases.txt $r/f2-stock-disabled/phases.txt $r/f2-stock-netrestart/phases.txt
blk $T "Installing the files into the template clone (hashes, rpm -V)" $P/logs/installs.txt
for d in $r/*; do
  blk $A "$(basename $d)" $d/phases.txt $d/fw-state-*.txt $d/restart-network.txt $d/start-firewall.txt
done
( cd $P && { echo "Packets while the firewall qube was shut down and while it booted, per run (from each phases.txt): seconds, allowed flow, UDP .77, UDP .78, TCP SYN"; echo; echo "phase: shutting the firewall qube down"; grep -H "shutting the firewall qube down" runs/*/phases.txt runs-second-lab/*/phases.txt | awk '{printf "%s %s %s %s %s %s\n", $1, $3, $4, $5, $6, $7}' | sed 's#/phases.txt:[0-9:.]*##' | column -t; echo; echo "forbidden packets in that phase, all runs: $(grep -h "shutting the firewall qube down" runs/*/phases.txt runs-second-lab/*/phases.txt | awk '{s+=$4+$5+$6} END {print s+0, "in", NR, "runs"}')"; echo; echo "phase: starting the firewall qube (until qvm-start returned)"; grep -H "starting the firewall qube" runs/*/phases.txt runs-second-lab/*/phases.txt | awk '{printf "%s %s %s %s %s %s\n", $1, $3, $4, $5, $6, $7}' | sed 's#/phases.txt:[0-9:.]*##' | column -t; } > logs/shutdown-and-boot-phases.txt )
sed -i -e 's#/root/completion-20261212/EXP-U27-ver#/root/u27v#g' -e 's#/srv/e2e/runs/EXP-U27-ver#/srv/u27v#g' -e 's#/srv/qubes-lab/runs/EXP-U27-ver#/srv/u27v#g' -e 's#EXP-U27-ver#u27v#g' $T
du -sh $P | cut -f1; find $P -type f | wc -l; wc -c $T $A $P/README.md | head -n 3; ls $P/runs $P/runs-second-lab | tr '\n' ' '; echo; grep -c "RECORDS AGREE" $P/logs/pcap-checks.txt; grep -v "RECORDS AGREE" $P/logs/pcap-checks.txt | cut -c1-200
