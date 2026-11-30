#!/bin/bash
# usage: gates.sh <ref> <tag>
# Upstream-equivalent daemon build, upstream fuzz harness, cppcheck for one ref.
set -u
B=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-core-qubesdb
R=/srv/qubes-lab/repos/qubes-core-qubesdb
ref=$1; tag=$2
T=$(mktemp -d $B/scratch/gates.XXXX)
git -C $R archive "$ref" | tar -x -C $T
sha=$(git -C $R rev-parse --short "$ref")
# 1. daemon/Makefile as used by the package build (-g -Wall -Werror -pie -fPIC -O2), real libvchan-xen
{
  echo "# $(date -u +%FT%TZ) $ref ($sha): make -C daemon SYSTEMD=0 with libvchan-xen from qubes-core-vchan-xen"
  PKG_CONFIG_PATH=$B/scratch/vroot/lib/pkgconfig make -C $T/daemon SYSTEMD=0 2>&1
  echo "make-exit=$?"
  ls -la $T/daemon/qubesdb-daemon 2>&1
} > $B/logs/build-daemon-$tag.log
# 2. upstream fuzz harness (fuzz/Makefile) with libFuzzer + ASan/UBSan
{
  echo "# $(date -u +%FT%TZ) $ref ($sha): fuzz/db-daemon_fuzzer, seed corpus then 300000 runs with -seed=1"
  cd $T/fuzz
  make CC=clang CXX=clang++ CFLAGS="-g -I. -I../daemon -I../include -DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION=1 -fsanitize=fuzzer-no-link,address,undefined" CXXFLAGS="-fsanitize=fuzzer,address,undefined" LIB_FUZZING_ENGINE="" db-daemon_fuzzer 2>&1
  echo "build-exit=$?"
  ./db-daemon_fuzzer seed-corpus/* 2>&1; echo "seeds-exit=$?"
  mkdir -p corpus && cp seed-corpus/* corpus/
  ./db-daemon_fuzzer -runs=300000 -seed=1 -max_len=4096 corpus 2>&1 | tail -5; echo "fuzz-exit=${PIPESTATUS[0]}"
} > $B/logs/fuzz-$tag.log 2>&1
# 3. cppcheck on the daemon sources (not run by upstream CI; extra check)
cd $T
cppcheck --enable=warning,portability --inline-suppr --quiet --template='{file}:{line}: {severity}: {id}: {message}' -I include -I daemon -I fuzz daemon/db-core.c daemon/db-cmds.c daemon/buffer.c daemon/db-daemon.c > $B/logs/cppcheck-$tag.log 2>&1
echo "cppcheck-exit=$?" >> $B/logs/cppcheck-$tag.log
cd /; rm -rf $T
echo "== $tag"; grep -E 'make-exit|warning|error' $B/logs/build-daemon-$tag.log | head -20
grep -E 'build-exit|seeds-exit|fuzz-exit|ERROR|SUMMARY|Done' $B/logs/fuzz-$tag.log
echo "cppcheck findings: $(grep -vc 'cppcheck-exit' $B/logs/cppcheck-$tag.log)"
