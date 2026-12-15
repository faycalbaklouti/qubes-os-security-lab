#!/bin/bash
# EXP-U36: build vm-log.c (qubes-core-agent-linux main) with ASan+UBSan against libqubes-pure sources (qubes-linux-utils main)
set -eu
cd /srv/lanes/EXP-U36/asan
AG=/srv/lanes/EXP-U36/src/qubes-core-agent-linux
LU=/srv/lanes/EXP-U36/src/qubes-linux-utils
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "agent=$(git -C $AG rev-parse origin/main) utils=$(git -C $LU rev-parse origin/main) $(gcc --version | head -1) icu=$(pkg-config --modversion icu-uc)"
rm -rf pure && mkdir pure
git -C $LU archive origin/main qrexec-lib | tar -x -C pure --strip-components=1
git -C $AG show origin/main:qubes-rpc/vm-log.c > vm-log.c
sha256sum vm-log.c
make -s -C pure unicode-allowlist-table.c >/dev/null
cp pure/pure.h inc/qubes/pure.h
SAN="-g -O1 -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=undefined"
gcc $SAN -Wall -Wextra -Werror -Iinc -c vm-log.c -o vm-log.o
gcc $SAN -Wall -Wextra -Werror -Iinc -c qdb_stub.c -o qdb_stub.o
for f in unicode qube-name parse-integer; do
  gcc $SAN -Wall -Wextra -Werror -Ipure $(pkg-config --cflags icu-uc) -fvisibility=hidden -DQUBES_PURE_IMPLEMENTATION -c pure/$f.c -o pure-$f.o
done
gcc $SAN -o vm-log-asan vm-log.o qdb_stub.o pure-unicode.o pure-qube-name.o pure-parse-integer.o
ls -la vm-log-asan
echo BUILD_OK
