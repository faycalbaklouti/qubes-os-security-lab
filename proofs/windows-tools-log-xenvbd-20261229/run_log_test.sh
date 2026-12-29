#!/bin/sh
# Pre-fix (base commit) vs post-fix (worktree HEAD) run of test_log_fwprintf.c.
# Usage: run_log_test.sh /path/to/qubes-windows-utils-worktree BASE_REV
set -u
WT=${1:?worktree}
BASE=${2:?base rev}
HERE=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d /tmp/log-test.XXXXXX)
trap 'rm -rf "$TMP"' EXIT

git -C "$WT" show "$BASE:src/log.c" > "$TMP/log_pre.c"
cp "$WT/src/log.c" "$TMP/log_post.c"

for v in pre post; do
    {
        python3 "$HERE/extract_c.py" "$TMP/log_$v.c" \
            --line '^static (WCHAR|char) g_(Buffer|BufferUtf8|PrefixBufferUtf8)\['
        python3 "$HERE/extract_c.py" "$TMP/log_$v.c" --fn _LogFormatUnlocked
    } > "$TMP/log_fn_$v.inc"
    gcc -Wall -Wextra -Werror -g -O0 -fno-omit-frame-pointer \
        -fsanitize=address,undefined -fno-sanitize-recover=undefined \
        -DVARIANT_NAME="\"$v-fix\"" -DLOG_SRC_INC="\"$TMP/log_fn_$v.inc\"" \
        -o "$TMP/test_$v" "$HERE/test_log_fwprintf.c" || exit 3
done

status=0
for v in pre post; do
    echo "=== $v-fix: $(git -C "$WT" rev-parse --short "$([ $v = pre ] && echo "$BASE" || echo HEAD)") src/log.c ==="
    for c in percent_echo percent_echo_raw empty_message plain_message; do
        out=$("$TMP/test_$v" $c 2>&1)
        rc=$?
        printf '%s\n' "$out" | grep -v '^    #[0-9][0-9]* \|^$\|^=\+[0-9]*=\+$' | head -16
        echo "  exit code: $rc"
        if [ $v = post ] && [ $rc -ne 0 ]; then status=1; fi
        if [ $v = pre ] && [ "$c" != plain_message ] && [ $rc -eq 0 ]; then status=1; fi
    done
done
exit $status
