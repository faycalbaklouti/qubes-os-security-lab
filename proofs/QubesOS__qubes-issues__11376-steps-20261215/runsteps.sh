#!/bin/bash
# usage: runsteps.sh <stepsfile>
# Runs each non-empty line as one command, as written, and prints the command and its output.
# Lines starting with '#' are printed as notes. '#!setup <cmd>' lines are test-system setup and '#!check <cmd>'
# lines are extra checks: both are run and printed as such, and neither is part of the steps.
# Lines between '#!block' and '#!end' are run together as one script.
# Each command runs from a temporary file, so its text is not on any process command line.
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
run() { printf '%s\n' "$1" > "$tmp"; bash "$tmp" < /dev/null 2>&1; rc=$?; [ $rc -ne 0 ] && echo "[exit status $rc]"; }
block=""; inblock=0
while IFS= read -r line <&3; do
  if [ "$inblock" = 1 ]; then
    if [ "$line" = '#!end' ]; then inblock=0; run "$block"; block=""; continue; fi
    echo "\$ $line"; block="$block$line"$'\n'; continue
  fi
  [ -z "$line" ] && continue
  case "$line" in
    '#!block') inblock=1;;
    '#!setup '*) c=${line#'#!setup '}; echo "# test system setup, not part of the steps: $c"; run "$c";;
    '#!check '*) c=${line#'#!check '}; echo "# check, not part of the steps: \$ $c"; run "$c";;
    '#'*) echo "$line";;
    *) echo "\$ $line"; run "$line";;
  esac
done 3< "$1"
