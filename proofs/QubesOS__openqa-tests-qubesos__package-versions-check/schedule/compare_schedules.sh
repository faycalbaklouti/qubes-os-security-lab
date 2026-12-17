#!/bin/sh
# Scratch: compare main.pm schedules of base and branch for every test suite
same=0; diff=0
while IFS= read -r s; do
  name=$(printf '%s' "$s" | perl -MJSON::PP -e 'print decode_json(<STDIN>)->{TEST}')
  b=$(perl /h.pl /base "$s" 2>/dev/null | tail -1)
  n=$(perl /h.pl /branch "$s" 2>/dev/null | tail -1)
  if [ "$b" = "$n" ] && [ -n "$b" ]; then same=$((same+1)); else diff=$((diff+1)); echo "DIFF $name"; echo "  base:   $b"; echo "  branch: $n"; fi
done < /suites.jsonl
echo "test suites with identical schedules: $same, different: $diff"
