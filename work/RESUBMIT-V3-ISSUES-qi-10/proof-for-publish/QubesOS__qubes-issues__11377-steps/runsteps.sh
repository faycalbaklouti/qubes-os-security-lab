#!/bin/bash
# usage: runsteps.sh FILE
# Runs each non-empty line of FILE as one command, exactly as written, and prints
# "$ <command>" before its output. Lines starting with '#' are printed as notes.
# A command that exits non-zero gets an "[exit status N]" line after its output.
while IFS= read -r line <&3; do
  [ -z "$line" ] && continue
  case "$line" in
    '#'*) printf '%s\n' "$line"; continue ;;
  esac
  printf '$ %s\n' "$line"
  bash -c "$line" 2>&1 </dev/null
  rc=$?
  [ "$rc" -ne 0 ] && printf '[exit status %s]\n' "$rc"
done 3<"$1"
