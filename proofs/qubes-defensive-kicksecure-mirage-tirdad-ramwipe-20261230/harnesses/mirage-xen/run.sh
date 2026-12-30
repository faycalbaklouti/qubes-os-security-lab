#!/bin/bash
## Usage: run.sh REPO_CHECKOUT
## Compiles the real gnttab_end_access() of lib/bindings/gnttab.c into a test
## program with a stand-in grant table and runs it.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$1"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/mxXXXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
## the function and the comment above it, up to the closing brace
awk '/^static bool gnttab_end_access/ { on = 1 } on { print } on && /^}/ { exit }' \
    "$REPO/lib/bindings/gnttab.c" > "$WORK/end_access.c"
[ -s "$WORK/end_access.c" ] || { echo "gnttab_end_access not found"; exit 2; }
gcc -Wall -Wextra -Werror -O1 -DGNTTAB_END_ACCESS_C="\"$WORK/end_access.c\"" \
    -o "$WORK/test" "$HERE/end_access_test.c"
"$WORK/test"
