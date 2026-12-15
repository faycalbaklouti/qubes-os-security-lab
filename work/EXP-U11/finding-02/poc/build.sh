#!/bin/bash
# EXP-U11 finding-02: build file-sender.exe from qubes-core-agent-windows (stock = main 02d51a1, patched = u11/file-sender-links)
# with mingw-w64 gcc; the windows-utils sources it needs are compiled in instead of linking windows-utils.dll.
# shim/PathCch.h maps the MSVC header name to mingw-w64 (case-sensitive file system).
# This is a test build for the before/after comparison, not the MSVC build that QWT ships.
set -e
B=/srv/qubes-lab/runs/EXP-U11/f02; S=/srv/qubes-lab/runs/EXP-U11/src
U=$S/qubes-windows-utils; A=$S/qubes-core-agent-windows
mkdir -p $B/build; cd $B/build
for side in stock patched; do
    rev=02d51a15f681ffc9207e2c02d823126c672c105d; [ $side = patched ] && rev=u11/file-sender-links
    rm -rf $side; mkdir -p $side/a
    git -C $A archive $rev src/qubes-rpc-services | tar -x -C $side/a
    F=$side/a/src/qubes-rpc-services
    (cd $F/file-sender && x86_64-w64-mingw32-windres file-sender.rc -O coff -o ../../../../manifest.o)
    x86_64-w64-mingw32-gcc -O1 -g0 -municode -DUNICODE -D_UNICODE -D_WIN32_WINNT=0x0A00 -DNDEBUG -D_CONSOLE -DWINDOWSUTILS_EXPORTS \
        -fms-extensions -w -I/srv/qubes-lab/runs/EXP-U11/f02/shim -I$U/include -I$F/common -I$F/file-sender \
        $F/file-sender/file-sender.c $F/file-sender/gui-progress.c $F/common/filecopy.c $F/common/filecopy-error.c \
        $U/src/log.c $U/src/config.c $U/src/error.c $U/src/qubes-io.c $U/src/utf8-conv.c $U/src/crc32.c $U/src/exec.c \
        $side/manifest.o -o file-sender-$side.exe -static -lshlwapi -lcomctl32 -lpathcch -luserenv -lwtsapi32 -ladvapi32 -lshell32 -lole32 -lversion
    echo "built file-sender-$side.exe from qubes-core-agent-windows $(git -C $A rev-parse --short $rev): $(sha256sum < file-sender-$side.exe | cut -c1-64)"
done
