#!/bin/bash
cd /work/proof
for mode in mixed ascii; do
  flag=""; [ "$mode" = ascii ] && flag="--ascii"
  : > logs/fuzz-$mode.log
  for seed in $(seq 100 114); do
    python3 fuzz_parser_equiv.py $seed 40000 $flag >> logs/fuzz-$mode.log 2>&1
  done
done
python3 - <<'PY'
import re, collections
for mode in ("mixed", "ascii"):
    tot = collections.Counter()
    cases = 0
    for line in open("logs/fuzz-%s.log" % mode):
        m = re.match(r"false-accepts (\S+) (\S+) (\d+)", line)
        if m: tot[(m.group(1), m.group(2))] += int(m.group(3))
        m = re.match(r"locales .* cases (\d+)", line)
        if m: cases += int(m.group(1))
    print("FUZZ", mode, "cases", cases, dict(sorted(tot.items())))
PY
echo FUZZALLDONE
