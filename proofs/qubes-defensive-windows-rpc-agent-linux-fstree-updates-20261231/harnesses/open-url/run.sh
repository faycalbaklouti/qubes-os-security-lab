#!/bin/bash
# Build the real open-url.c against a small model of Win32 and feed it requests.
# Usage: run.sh <core-agent-windows tree> <workdir>
# Exit status: number of failed cases.
set -u
SRC="${1:?tree}"
WORK="${2:?workdir}"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$WORK"

gcc -std=gnu17 -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined \
    -Wall -Wextra -Wno-unknown-pragmas -Wno-pointer-to-int-cast -Wno-unused-parameter \
    -I"$HERE/stubs" -o "$WORK/open-url" \
    "$HERE/main.c" "$SRC/src/qubes-rpc-services/open-url/open-url.c" || exit 99

fail=0
# check NAME EXPECT(run|refuse) INPUT (a printf format)
check() {
    local name="$1" expect="$2" input="$3" out rc ran=refuse
    out="$(printf "$input" | "$WORK/open-url" 2>"$WORK/stderr")"
    rc=$?
    case "$out" in SHELLEXECUTE:*) ran=run ;; esac
    if [ "$rc" -ge 100 ]; then
        echo "FAIL $name: sanitizer or crash, status $rc"
        head -5 "$WORK/stderr" | sed 's/^/    /'
        fail=$((fail + 1))
        return
    fi
    if [ "$ran" != "$expect" ]; then
        echo "FAIL $name: expected $expect, got $ran"
        fail=$((fail + 1))
    else
        echo "ok   $name ($ran)"
    fi
}

check 'https URL'                 run     'https://example.org/a?b=c'
check 'http URL, trailing LF'     run     'http://example.org\n'
check 'http URL, trailing CRLF'   run     'http://example.org\r\n'
check 'ftp URL'                   run     'ftp://example.org/file'
check 'drive path'                refuse  'C:\\Windows\\System32\\cmd.exe'
check 'UNC path'                  refuse  '\\\\attacker\\share\\payload.exe'
check 'bare file name'            refuse  'calc.exe'
check 'file: URL'                 refuse  'file:///C:/Windows/System32/cmd.exe'
check 'ms-msdt scheme'            refuse  'ms-msdt:/id PCWDiagnostic'
check 'scheme only'               refuse  'https://'
check 'upper case scheme'         refuse  'HTTP://example.org'
check 'space in URL'              refuse  'https://example.org/a b'
check 'tab in URL'                refuse  'https://example.org/a\tb'
check 'LF in the middle'          refuse  'https://example.org\nC:\\cmd.exe'
check 'embedded NUL'              refuse  'https://example.org\000C:\\cmd.exe'
check 'DEL byte'                  refuse  'https://example.org/\177'
check 'empty request'             refuse  ''
check 'only a newline'            refuse  '\n'
# 4096 bytes fill the buffer, so the request may have been cut
check 'full buffer'               refuse  "https://example.org/$(head -c 4077 /dev/zero | tr '\0' a)"
check 'longest accepted'          run     "https://example.org/$(head -c 4070 /dev/zero | tr '\0' a)"
# the input has no NUL: the old code passed unterminated heap memory on
check 'no NUL after the input'    run     'https://example.org/x'

echo "failed cases: $fail"
exit "$fail"
