#!/bin/bash
# Runs every line of $2 (default plan.txt) matching $1.
D=/root/e2e/MV2-T/fw; cd $D; . ./probes.env
P=${2:-plan.txt}
grep -v '^#' $P | grep -E "${1:-.}" | while read -r a b c d e f; do
  [ -z "$a" ] && continue
  if [ "$a" = reload ]; then ./reload.sh "$b" "$c" < /dev/null > /dev/null 2>&1; echo "reload $b $c rc=$?"; continue; fi
  ./case.sh "$a" "$b" "$c" "$d" "$e" ${!f} < /dev/null > /dev/null 2>&1; echo "case $c rc=$? $(date -u +%T)"
done
echo CASES-DONE
