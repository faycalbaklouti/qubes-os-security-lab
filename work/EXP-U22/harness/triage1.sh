#!/bin/bash
cd /pc
ls -la | head -30
for f in *crash*; do
  echo "################ $f"
  v=$(echo $f | cut -d- -f2); t=$(echo $f | cut -d- -f1)
  bash /work/harness/replay.sh $t $v /pc/$f 2>&1 | grep -E "U22-|ERROR: |SUMMARY|replay rc|    #[0-6] 0x" | cut -c1-200 | head -14
done
