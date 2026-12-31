# shellcheck shell=bash
# Helpers that the harnesses of this directory share. A harness sources this
# file, calls check for every behaviour and ends with finish. Every check
# prints one line that starts with PASS or FAIL.

fails=0

# check DESCRIPTION COMMAND [ARGUMENT]...
check() {
    local description=$1
    shift
    if "$@"; then
        echo "PASS: $description"
    else
        echo "FAIL: $description"
        fails=$((fails + 1))
    fi
}

finish() {
    [ "$fails" = 0 ]
}

# Writes a file that logs its arguments, one call per line, to $LOG_FILE.
make_logging_stub() {   # PATH
    printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$LOG_FILE"' > "$1"
    chmod +x "$1"
}
