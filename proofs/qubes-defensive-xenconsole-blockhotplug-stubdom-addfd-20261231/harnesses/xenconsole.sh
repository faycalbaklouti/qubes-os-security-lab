#!/bin/bash
# Build the unmodified tools/console/client/main.c of the base and of the
# patched Xen tree against stub Xen libraries and check what reaches the
# terminal when the domain console prints an ESC byte.
set -euo pipefail
H="$OUT/harnesses"
mkdir -p "$RUN/xenconsole/lock"
for t in base fixed; do
    gcc -O2 -Wall -Werror -Wno-unused-but-set-variable -fsanitize=address,undefined \
        -I"$H/stubinc" -DXEN_LOCK_DIR="\"$RUN/xenconsole/lock\"" \
        -o "$RUN/xenconsole/xenconsole-$t" \
        "$RUN/xen-$t/tools/console/client/main.c" "$H/xenconsole_stub.c"
done
echo "built tools/console/client/main.c from both trees with -Wall -Werror and ASan/UBSan"

run() { python3 "$H/xenconsole_run.py" "$RUN/xenconsole/xenconsole-$1" "${@:2}"; }
plain="b'A\\x1b[31mB\\x1b[0m\\n'"
dotted="b'A.[31mB.[0m\\n'"
fail=0
check() {  # tree label expected env args...
    local tree="$1" label="$2" want="$3" got
    got="$(run "$tree" "${@:4}")"
    if [ "$got" = "$want" ]; then
        echo "ok   $tree $label: $got"
    else
        echo "FAIL $tree $label: got $got, want $want"
        fail=1
    fi
}
echo "-- patched tree"
check fixed "default" "$dotted" -
check fixed "--escape ^a" "$dotted" - --escape ^a
check fixed "--escape ^a --no-replace-escape" "$plain" - --escape ^a --no-replace-escape
check fixed "-r" "$plain" - -r
check fixed "XEN_CONSOLE_REPLACE_ESCAPE=0" "$plain" 0
check fixed "XEN_CONSOLE_REPLACE_ESCAPE=1 --escape ^a" "$dotted" 1 --escape ^a
echo "-- base tree (the defect: --escape keeps the raw ESC byte)"
check base "default" "$dotted" -
check base "--escape ^a" "$plain" - --escape ^a
[ "$fail" = 0 ]
echo "xenconsole: --escape keeps the ESC replacement in the patched tree and drops it in the base tree"
