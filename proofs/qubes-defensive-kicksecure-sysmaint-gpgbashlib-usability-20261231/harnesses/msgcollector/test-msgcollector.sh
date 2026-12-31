#!/bin/bash
# Checks the changed code of msgcollector in the tree TREE. HELPER-TREE is a tree
# of helper-scripts, which msgcollector_shared sources.
#
# Usage: test-msgcollector.sh TREE HELPER-TREE

TREE=$(cd "$1" && pwd)
HELPER=$(cd "$2" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/../lib.sh"
WORK=$(mktemp -d /tmp/test-msgcollector.XXXXXX)
trap 'rm -rf -- "$WORK"' EXIT
export LOG_FILE=$WORK/log HELPER_SCRIPTS_PATH=$HELPER
mkdir "$WORK/bin"

# --- bash.bash_logout.anondist: the process that it signals

sed "s|/usr/libexec/msgcollector/msgcollector_shared|$TREE/usr/libexec/msgcollector/msgcollector_shared|" \
    "$TREE/etc/bash.bash_logout.anondist" > "$WORK/bash_logout"

logout() {   # CONTENT OF msgdispatcher_pidcli
    rm -rf "$WORK/run"
    mkdir -p "$WORK/run/msgcollector"
    printf '%s' "$1" > "$WORK/run/msgcollector/msgdispatcher_pidcli"
    : > "$LOG_FILE"
    XDG_RUNTIME_DIR=$WORK/run PATH="$WORK/bin:$PATH" bash -c \
        'tty() { echo /dev/tty1; }; kill() { printf "kill %s\n" "$*" >> "$LOG_FILE"; }; source "$1"' _ "$WORK/bash_logout" \
        > /dev/null 2>&1
}
killed() { grep -qx 'kill -s sigterm 12345' "$LOG_FILE"; }
not_killed() { [ ! -s "$LOG_FILE" ]; }

logout $'12345\n'
check "bash_logout: a process ID is signalled" killed
logout '12345'
check "bash_logout: a process ID without a newline is signalled" killed
logout '0'
check "bash_logout: 0 is not signalled" not_killed
logout '-1'
check "bash_logout: -1 is not signalled" not_killed
logout 'abc'
check "bash_logout: text is not signalled" not_killed
logout '12345 67890'
check "bash_logout: two numbers are not signalled" not_killed
logout ''
check "bash_logout: an empty file is not signalled" not_killed

printf '%s\n' '#!/bin/sh' 'exec sleep 30' > "$WORK/bin/cat"
chmod +x "$WORK/bin/cat"
printf '%s\n' 12345 > "$WORK/run/msgcollector/msgdispatcher_pidcli"
XDG_RUNTIME_DIR=$WORK/run PATH="$WORK/bin:$PATH" timeout 10 bash -c \
    'tty() { echo /dev/tty1; }; kill() { :; }; source "$1"' _ "$WORK/bash_logout" > /dev/null 2>&1
logout_status=$?
check "bash_logout: a read that does not return ends within 10 seconds (status $logout_status)" test "$logout_status" != 124
rm -f "$WORK/bin/cat"

# --- tb_updater_gui.py: the spans of the grid layout

bad_spans=$(python3 - "$TREE/usr/libexec/msgcollector/tb_updater_gui.py" <<'EOF'
import ast
import sys

tree = ast.parse(open(sys.argv[1], encoding="utf-8").read())
for node in ast.walk(tree):
    if (
        isinstance(node, ast.Call)
        and isinstance(node.func, ast.Attribute)
        and node.func.attr == "addWidget"
        and len(node.args) == 5
    ):
        for span in node.args[3:]:
            if not (isinstance(span, ast.Constant) and isinstance(span.value, int) and span.value >= 1):
                print(f"line {node.lineno}: {ast.unparse(node)}")
                break
EOF
)
check "tb_updater_gui: every addWidget call with spans has a row and a column span of at least 1" test -z "$bad_spans"

finish
