#!/bin/bash
# usage: jobs.sh <jobs file>; each line: <name> <rev> [pytest args...]; runs one at a time
W=/work/lane
while read -r name rev args; do
  [ -z "$name" ] && continue
  out=$W/ci/$name; mkdir -p $out
  echo "START $name $(date -u +%H:%M:%S)"
  $W/tools/ci-run.sh $W/qca "$rev" $out "$args" > $out/console.txt 2>&1
  echo "DONE $name $(date -u +%H:%M:%S) $(grep -E 'passed|failed' $out/tests.log | tail -1) | $(tr '\n' ' ' < $out/exit-codes.txt)"
done < "$1"
echo "ALL-JOBS-DONE $1"
