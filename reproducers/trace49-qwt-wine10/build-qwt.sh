#!/bin/bash
# Builds Win64 PE binaries from the real QWT sources with mingw-w64.
# usage: build-qwt.sh <pre|post>
set -euo pipefail
R=${QWT_RUN_DIR:-/tmp/qwt-win32}
V=$1
CC=x86_64-w64-mingw32-gcc
OUT=$R/build/out/$V
mkdir -p $OUT
if [ $V = pre ]; then U=$R/work/pre/utils; COU=$R/work/pre/core; CVF=$R/work/pre/core; CF1=$R/work/pre/core
else U=$R/work/post/utils; COU=$R/work/post/core-openurl; CVF=$R/work/post/core-vmfe; CF1=$R/work/post/core-f1; fi
# -Wno-error=incompatible-pointer-types: upstream exec.c passes PSID* where GCC 14 wants PVOID* (pre-existing, MSVC accepts)
COMMON="-O1 -g -D__USE_MINGW_ANSI_STDIO=0 -DUNICODE -D_UNICODE -I$R/build/shim -Wall -Wno-error=incompatible-pointer-types -Wno-unknown-pragmas"
echo "== [$V] windows-utils.dll from $(git -C $U log -1 --format='%h %s')"
SRCS=$(ls $U/src/*.c | grep -v vchan-common.c)
$CC $COMMON -I$U/include -DWINDOWSUTILS_EXPORTS -shared -o $OUT/windows-utils.dll $SRCS \
  -Wl,--out-implib,$OUT/libwindows-utils.a -lshlwapi -lwtsapi32 -luserenv -lversion -ladvapi32 -lpathcch -lrpcrt4 
LINK="-L$OUT -lwindows-utils -lshlwapi -lrpcrt4 -ladvapi32"
echo "== [$V] open-url.exe from $(git -C $COU log -1 --format='%h %s')"
$CC $COMMON -I$U/include -municode -mwindows -o $OUT/open-url.exe $COU/src/qubes-rpc-services/open-url/open-url.c $LINK
echo "== [$V] vm-file-editor.exe from $(git -C $CVF log -1 --format='%h %s')"
$CC $COMMON -I$U/include -I$CVF/src/qubes-rpc-services/common -municode -mconsole -o $OUT/vm-file-editor.exe $CVF/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c $LINK
echo "== [$V] qrexec-client-vm.exe from $(git -C $R/work/pre/core log -1 --format='%h %s') (client is unchanged)"
$CC $COMMON -I$U/include -municode -mconsole -o $OUT/qrexec-client-vm.exe $R/work/pre/core/src/qrexec-client-vm/qrexec-client-vm.c $LINK
echo "== [$V] f1-trigger-server.exe: real qrexec-agent.c functions from $(git -C $CF1 log -1 --format='%h %s')"
python3 $R/build/f1/extract.py $CF1/src/qrexec-agent/qrexec-agent.c > $OUT/f1-extract.inc
$CC $COMMON -I$U/include -I$CF1/src/qrexec-agent -I$OUT -municode -mconsole -o $OUT/f1-trigger-server.exe $R/build/f1/trigger-server.c $LINK -lwtsapi32
sha256sum $OUT/*.exe $OUT/*.dll | sed "s|$OUT/||"
file $OUT/*.exe $OUT/*.dll | sed "s|$OUT/||"
