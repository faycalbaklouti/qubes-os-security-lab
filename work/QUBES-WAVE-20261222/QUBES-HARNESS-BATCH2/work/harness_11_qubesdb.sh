#!/bin/sh
set -u

WORK="<lanes>/QUBES-HARNESS-BATCH2/work"
QDB="<lanes>/qubeswave/trees/r44/qubes-core-qubesdb"
VCHAN="<lanes>/qubeswave/trees/r44/qubes-core-vchan-xen/vchan"

echo "=== Building harness_11a (Q44-G-0055-02) with -Wall -Wextra -fsanitize=address,undefined ==="
gcc -Wall -Wextra -Wno-unused-parameter -g -fsanitize=address,undefined \
    -I"$QDB/include" -I"$QDB/daemon" -I"$VCHAN" \
    "$WORK/harness_11a_qubesdb_buffer.c" \
    "$QDB/daemon/db-cmds.c" \
    "$QDB/daemon/db-core.c" \
    "$QDB/daemon/buffer.c" \
    -Wl,--wrap=malloc \
    -o "$WORK/harness_11a_qubesdb_buffer" 2>&1
RC1=$?
echo "[BUILD 11a] rc=$RC1"

echo "=== Running harness_11a ==="
ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
    "$WORK/harness_11a_qubesdb_buffer" 2>&1
RUN1=$?
echo "[RUN 11a] rc=$RUN1"

echo ""
echo "=== Building harness_11b (Q44-G-0053-01) with -Wall -Wextra -fsanitize=address,undefined ==="
gcc -Wall -Wextra -Wno-unused-parameter -g -fsanitize=address,undefined \
    -I"$QDB/include" \
    "$WORK/harness_11b_qdb_client_watch.c" \
    -o "$WORK/harness_11b_qdb_client_watch" 2>&1
RC2=$?
echo "[BUILD 11b] rc=$RC2"

echo "=== Running harness_11b ==="
ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
    "$WORK/harness_11b_qdb_client_watch" 2>&1
RUN2=$?
echo "[RUN 11b] rc=$RUN2"

rm -f "$WORK/harness_11a_qubesdb_buffer" "$WORK/harness_11b_qdb_client_watch"

if [ "$RC1" -eq 0 ] && [ "$RUN1" -eq 0 ] && [ "$RC2" -eq 0 ] && [ "$RUN2" -eq 0 ]; then
    exit 0
fi
exit 1
