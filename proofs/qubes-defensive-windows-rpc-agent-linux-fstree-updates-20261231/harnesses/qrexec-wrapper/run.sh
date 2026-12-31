#!/bin/bash
# Compile StartChild() from the real qrexec-wrapper.c against a model of the
# process creation calls and check when it falls back to running as SYSTEM.
# Usage: run.sh <core-agent-windows tree> <workdir>
# Exit status: number of failed cases.
set -u
SRC="${1:?tree}"
WORK="$(realpath -m "${2:?workdir}")"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$WORK"

awk '/^DWORD StartChild\(/ { on = 1 } on { print } on && /^}/ { exit }' \
    "$SRC/src/qrexec-wrapper/qrexec-wrapper.c" > "$WORK/start-child.c"
[ -s "$WORK/start-child.c" ] || { echo "StartChild() not found"; exit 99; }

gcc -std=gnu17 -g -O1 -fsanitize=address,undefined -Wall -Wextra -Werror \
    -I"$HERE" -include "$HERE/model.h" -o "$WORK/start-child" \
    "$HERE/main.c" "$WORK/start-child.c" || exit 99
"$WORK/start-child"
