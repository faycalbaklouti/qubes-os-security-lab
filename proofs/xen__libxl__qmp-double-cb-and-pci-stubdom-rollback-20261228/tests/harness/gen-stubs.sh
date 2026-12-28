#!/bin/sh
set -eu

if [ "$#" -lt 3 ]; then
    echo "Usage: $0 <tree> <variant> <harness-obj-dir> [extra-libs...]" >&2
    exit 2
fi

TREE="$1"
VARIANT="$2"
OBJDIR="$3"
shift 3
EXTRA_LIBS="$*"

W="/tmp/libxl-harness"
HARNESS="$W/tests/harness"
BUILD="$W/work/build-$TREE"
OUT="$W/out/$TREE-$VARIANT"
STUB_C="$HARNESS/stubs-$TREE.c"
STUB_O="$OBJDIR/stubs-$TREE.o"
PROBE="$OBJDIR/.link-probe"
LOG="$OBJDIR/.link-probe.err"
SYMLIST="$OBJDIR/.stubs-$TREE.list"

LIBXL="$OUT/libxenlight.a"
LIBTOOLLOG="$BUILD/tools/libs/toollog/libxentoollog.a"
LIBTOOLCORE="$BUILD/tools/libs/toolcore/libxentoolcore.a"

SAN="-fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer"
WRAPS="-Wl,--wrap=fopen,--wrap=open,--wrap=opendir,--wrap=lstat,--wrap=access,--wrap=gettimeofday,--wrap=usleep,--wrap=libxl__ev_child_kill_deregister"

HARNESS_OBJS="$OBJDIR/h_time.o $OBJDIR/h_osevent.o $OBJDIR/h_loop.o $OBJDIR/h_xc.o $OBJDIR/h_xs.o $OBJDIR/h_sys.o $OBJDIR/h_qmp.o $OBJDIR/h_main.o"

: > "$SYMLIST"

write_stubs_c() {
    {
        echo 'extern void h_unexpected_call(const char *name) __attribute__((noreturn));'
        echo ''
        while IFS= read -r sym; do
            [ -n "$sym" ] || continue
            printf 'void %s(void);\n' "$sym"
            printf 'void %s(void) { h_unexpected_call("%s"); }\n' "$sym" "$sym"
        done < "$SYMLIST"
    } > "$STUB_C"
}

iter=0
while [ "$iter" -lt 8 ]; do
    iter=$((iter + 1))
    write_stubs_c
    gcc -g -O1 -Wall -Wextra -Werror $SAN -c "$STUB_C" -o "$STUB_O"
    if gcc -g -O1 $SAN $WRAPS \
        $HARNESS_OBJS "$LIBXL" "$STUB_O" "$LIBTOOLLOG" "$LIBTOOLCORE" \
        $EXTRA_LIBS -o "$PROBE" 2>"$LOG"; then
        rm -f "$PROBE" "$LOG"
        count=$(wc -l < "$SYMLIST" | tr -d ' ')
        echo "gen-stubs: $STUB_C ready ($count abort-stubs, $iter iteration(s))"
        exit 0
    fi

    NEW_SYMS="$OBJDIR/.stubs-new.list"
    python3 - "$LOG" > "$NEW_SYMS" <<'PY'
import re, sys
prefixes = (
    "xc_", "xs_", "xenevtchn_", "xenhypfs_", "xengnttab_",
    "xenforeignmemory_", "xendevicemodel_", "xencall_", "xenmanage_",
)
found = set()
with open(sys.argv[1], "r", errors="replace") as f:
    for line in f:
        for m in re.finditer(r"undefined reference to [`']([A-Za-z0-9_]+)['`]", line):
            s = m.group(1)
            if s.startswith(prefixes):
                found.add(s)
for s in sorted(found):
    print(s)
PY

    MERGED="$OBJDIR/.stubs-merged.list"
    sort -u "$SYMLIST" "$NEW_SYMS" > "$MERGED"
    if cmp -s "$SYMLIST" "$MERGED"; then
        echo "gen-stubs: link still failing with non-stub errors:" >&2
        cat "$LOG" >&2
        rm -f "$PROBE" "$NEW_SYMS" "$MERGED"
        exit 1
    fi
    mv "$MERGED" "$SYMLIST"
    rm -f "$NEW_SYMS"
done

echo "gen-stubs: exceeded max iterations" >&2
cat "$LOG" >&2
exit 1
