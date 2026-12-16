#!/bin/sh
# Scratch three-arm check for the qubesdb_write() allocation order.
# Usage: run_alloc_check.sh <checkout> <git rev> <label>
# Builds the daemon sources at <rev> with the daemon's own flags
# (daemon/Makefile: -g -Wall -Werror -O2 -fPIC) plus the fuzzer's vchan
# stubs, links scratch/alloc_check.c with a malloc() that fails for one size,
# and runs it.
set -e
repo=$1 rev=$2 label=$3
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
git -C "$repo" archive "$rev" | tar -x -C "$tmp"
cd "$tmp"
flags="-g -Wall -Werror -O2 -fPIC -Iinclude -Idaemon -Ifuzz -DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION=1"
echo "== $label: $(git -C "$repo" rev-parse --short "$rev") ($(${CC:-gcc} --version | head -1))"
${CC:-gcc} $flags -Wno-unused-parameter -c daemon/buffer.c daemon/db-cmds.c daemon/db-core.c daemon/db-daemon.c
${CC:-gcc} -g -O2 -Iinclude -Idaemon -Ifuzz -DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION=1 -w -c fuzz/db-daemon_fuzzer.c
${CC:-gcc} -g -O2 -Wall -Werror -Iinclude -Idaemon -Ifuzz -c "$here/alloc_check.c"
${CC:-gcc} -o alloc_check alloc_check.o buffer.o db-cmds.o db-core.o db-daemon.o db-daemon_fuzzer.o -Wl,--wrap=malloc
./alloc_check 2>&1
cd /
rm -rf "$tmp"
