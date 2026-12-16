#!/bin/bash
# usage: runsteps.sh <stepsfile>: runs each non-empty line as one command (as written), printing the command and its output.
# Lines starting with '#' are printed as notes. Lines starting with '#!setup ' are test-system setup: they are run and
# printed as such; they are not part of the steps. Lines between '#!block' and '#!end' are run together as one script.
block=""; inblock=0
while IFS= read -r line <&3; do
  if [ "$inblock" = 1 ]; then
    if [ "$line" = '#!end' ]; then inblock=0; bash -c "$block" 2>&1 < /dev/null; rc=$?; [ $rc -ne 0 ] && echo "[exit status $rc]"; block=""; continue; fi
    echo "\$ $line"; block="$block$line"$'\n'; continue
  fi
  [ -z "$line" ] && continue
  case "$line" in
    '#!block') inblock=1; continue;;
    '#!setup '*) c=${line#'#!setup '}; echo "# test system setup, not part of the steps: $c"; bash -c "$c" 2>&1 < /dev/null; continue;;
    '#'*) echo "$line"; continue;;
  esac
  echo "\$ $line"
  bash -c "$line" 2>&1 < /dev/null
  rc=$?; [ $rc -ne 0 ] && echo "[exit status $rc]"
done 3< "$1"
