#!/bin/sh
# Prints the function that starts with the line matching PATTERN, up to its
# closing brace at the start of a line. Usage: extract-function.sh FILE PATTERN
awk -v pat="$2" 'index($0, pat) == 1 { p = 1 } p { print } p && /^}/ { exit }' "$1"
