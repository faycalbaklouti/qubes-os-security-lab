#!/bin/bash
# Usage: gui_agent_selection.sh TREE
#
# Cuts process_xevent_selection() out of TREE/gui-agent/vmside.c, builds it with
# stand-ins for the rest of the agent and runs it against a private Xvfb. Exit
# code 1 means that a check failed.
set -u
here=$(cd "$(dirname "$0")" && pwd)
tree=$1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

awk '
    index($0, "static void process_xevent_selection(") == 1 { on = 1 }
    on { print }
    on && /^}/ { exit }' "$tree/gui-agent/vmside.c" >"$work/vmside_function.c"
if ! [ -s "$work/vmside_function.c" ]; then
    echo "cannot find process_xevent_selection in $tree"
    exit 2
fi

gcc -std=gnu11 -g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined \
    -fno-sanitize-recover=undefined -I"$work" \
    -o "$work/harness" "$here/gui_agent_selection.c" -lX11 || exit 2
xvfb-run -a "$work/harness"
