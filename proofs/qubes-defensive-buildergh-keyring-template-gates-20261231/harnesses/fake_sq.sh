#!/bin/bash
# Stand-in for "sq keyring merge": the keyring is the sorted union of the
# lines of its input files, and a missing input is an error.
[ "$1 $2 $3" = "keyring merge --overwrite" ] || exit 2
[ "$4" = "--output" ] || exit 2
out="$5"
shift 5
[ "$#" -gt 0 ] || exit 1
for f in "$@"; do
    [ -f "$f" ] || exit 1
done
cat "$@" | sort -u > "$out.new" && mv "$out.new" "$out"
