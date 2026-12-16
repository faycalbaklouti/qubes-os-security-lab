#!/bin/bash
# render12.sh <script> <out>: write the policy that dom0/12 would install for DEV=win-idd-mgmt,
# with only cat on PATH and an empty working dir (the heredoc's stray backticks then run nothing).
set -u
src=$(readlink -f "$1"); out=$(readlink -f "$2" 2>/dev/null || echo "$2")
tmp=$(mktemp -d); mkdir "$tmp/bin" "$tmp/cwd"; ln -s "$(command -v cat)" "$tmp/bin/cat"
body=$(sed -n '/^cat > "\$POLICY" <<EOF$/,/^EOF$/p' "$src")
( cd "$tmp/cwd" && env -i PATH="$tmp/bin" DEV=win-idd-mgmt POLICY="$out" /bin/bash -c "$body" ) 2>"$out.stderr"
rm -rf "$tmp"
