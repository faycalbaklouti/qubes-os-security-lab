#!/bin/sh
set -u
top=/srv/qubes-lab/runs/EXP-U56/fuzz
i=0
while [ "$(grep -l FUZZ-DONE $top/run-*/meta.txt 2>/dev/null | wc -l)" -lt 4 ] && [ $i -lt 1080 ]; do
    sleep 10
    i=$((i + 1))
done
grep -c FUZZ-DONE $top/run-*/meta.txt
pgrep -f "fuzz-run.sh" >/dev/null && echo "FUZZ-STILL-RUNNING" || echo "FUZZ-ALL-DONE $(date -u +%FT%TZ)"
python3 $top/fuzz-stats.py >$top/stats.md 2>$top/stats-detail.txt
cat $top/stats.md
sh $top/fuzz-triage.sh >$top/triage-run.log 2>&1
tail -40 $top/triage/final/summary.txt
rm -rf $top/pack
mkdir -p $top/pack
for r in $top/run-*; do
    n=$(basename $r)
    mkdir -p $top/pack/$n
    cp $r/meta*.txt $r/fuzz*.log $top/pack/$n/ 2>/dev/null
    cp -r $r/artifacts $top/pack/$n/
    tar czf $top/pack/$n/corpus.tgz -C $r corpus
done
cp $top/stats.md $top/stats-detail.txt $top/build-4.19.6.log $top/build-4.22.0.log $top/fuzz-build.sh $top/fuzz-run.sh $top/fuzz-restart-emul.sh $top/pack/
cp -r $top/triage $top/pack/
tar czf $top/fuzz-pack.tgz -C $top pack
ls -la $top/fuzz-pack.tgz
echo FUZZ-FINAL-END
