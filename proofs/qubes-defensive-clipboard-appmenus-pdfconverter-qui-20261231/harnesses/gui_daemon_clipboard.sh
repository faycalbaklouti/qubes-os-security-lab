#!/bin/bash
# Usage: gui_daemon_clipboard.sh TREE GUI_COMMON_INCLUDE
#
# Cuts the clipboard functions out of TREE/gui-daemon/xside.c, builds them with
# stand-ins for the rest of the daemon and runs the checks. Exit code 1 means
# that a check failed.
set -u
here=$(cd "$(dirname "$0")" && pwd)
tree=$1
include=$2
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

extract() { # file start-pattern
    awk -v start="$2" '
        index($0, start) == 1 { on = 1 }
        on { print }
        on && /^}/ { exit }' "$1"
}

{
    extract "$tree/gui-daemon/xside.c" 'static void get_qubes_clipboard_image('
} >"$work/xside_functions.c"
extract "$tree/gui-daemon/xside.h" 'struct clipboard_metadata {' >"$work/clipboard_metadata.h"
if ! [ -s "$work/xside_functions.c" ] || ! [ -s "$work/clipboard_metadata.h" ]; then
    echo "cannot find the clipboard code in $tree"
    exit 2
fi

gcc -std=gnu11 -g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined \
    -fno-sanitize-recover=undefined -I"$work" -I"$include" \
    -o "$work/harness" "$here/gui_daemon_clipboard.c" || exit 2
cd "$work" && ./harness
