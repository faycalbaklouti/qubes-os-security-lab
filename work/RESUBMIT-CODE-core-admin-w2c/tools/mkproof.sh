#!/bin/bash
# Build the three proof folders from the lab logs, the unit-arm logs and the final branches.
# README.md files are written separately and kept if present. Usage: mkproof.sh
set -e
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2c
P=$L/proof-for-publish
G=$L/src/qubes-core-admin
cd $L
pl() { python3 tools/publog.py "$1" "$2"; }
fresh() {
  local d=$1 keep=
  if [ -f $d/README.md ]; then keep=$(mktemp); cp $d/README.md $keep; fi
  rm -rf $d; mkdir -p $d/scripts
  if [ -n "$keep" ]; then mv $keep $d/README.md; fi
}
patches() { git -C $G format-patch -q --no-signature -o $1 d6f47cb4..$2; }
lint() { grep -E "^== |rc=|E0401|rated|Success|issues" logs/ci2-new-$1.log > $2; }

d=$P/QubesOS__qubes-core-admin__1021; fresh $d
pl lablogs2/block-stock1.log $d/block-stock-before.log
pl lablogs2/block-pr1021.log $d/block-patched.log
pl lablogs2/block-stock2.log $d/block-stock-after.log
pl lablogs2/swap.log $d/package-swap.log
pl e2e/block.sh $d/scripts/block.sh; pl e2e/lib.sh $d/scripts/lib.sh
cp logs/1021-final-arms.txt $d/unit-arms.txt; lint 1021 $d/lint.txt; patches $d w2c-1021

d=$P/QubesOS__qubes-core-admin__1023; fresh $d
pl lablogs2/features-stock1.log $d/features-stock-before.log
pl lablogs2/features-mainbase.log $d/features-main-unpatched.log
pl lablogs2/features-pr1023f.log $d/features-patched.log
pl lablogs2/features-stock3.log $d/features-stock-after.log
pl lablogs2/swap.log $d/package-swap.log
pl lablogs2/swap3.log $d/package-swap-final-build.log
pl e2e/features.sh $d/scripts/features.sh; pl e2e/lib.sh $d/scripts/lib.sh
cp logs/1023-final-arms.txt $d/unit-arms.txt; lint 1023 $d/lint.txt; patches $d w2c-1023

d=$P/QubesOS__qubes-core-admin__1024; fresh $d
pl lablogs2/backup-stock1.log $d/backup-stock-before.log
pl lablogs2/backup-pr1024c1.log $d/backup-first-commit.log
pl lablogs2/s4-pr1024c1.log $d/cancel-then-target-full-first-commit.log
pl lablogs2/backup-pr1024h.log $d/backup-both-commits.log
pl lablogs2/s4-pr1024h.log $d/cancel-then-target-full-both-commits.log
pl lablogs2/backup-stock5.log $d/backup-stock-after.log
for m in cancel fill; do
  pl lablogs2/local-stock-$m.log $d/local-target-$m-stock.log
  pl lablogs2/local-pr1024h-$m.log $d/local-target-$m-both-commits.log
done
pl lablogs2/swap4.log $d/package-swap-first-commit.log
pl lablogs2/swap5.log $d/package-swap-both-commits.log
pl lablogs2/swap6.log $d/package-swap-local-target.log
for f in backup.sh s4.sh local.sh lib.sh; do pl e2e/$f $d/scripts/$f; done
cp PR-1024/evidence/sigpipe_probe.out $d/sender-return-codes.txt; cp tools/sigpipe_probe.py $d/scripts/sender-return-codes.py
cp logs/1024-final-arms.txt $d/unit-arms.txt; lint 1024 $d/lint.txt; patches $d w2c-1024

sed -i 's#/srv/lanes/RESUBMIT-CODE-core-admin-w2c/##g' $P/*/unit-arms.txt
du -sh $P/*
echo "--- strings that must not be published"
grep -rn -i -E "w2c|RESUBMIT|e2e1|lab2|aws[0-9]?\b|perf[23]bm|[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}|e2e-[a-z0-9]+-|qdb-test|qrx-|l1b-|j2-pdf|k1b|ses_|/srv/|lanes|fable|opus|gemini|gpt" $P | cut -c1-200 | head -30
echo "(end of list)"
