#!/bin/bash
# Builds the Win64 GUI-agent test drivers from the real sources.  usage: build-gui.sh <pre|post>
set -euo pipefail
R=${QWT_RUN_DIR:-/tmp/qwt-win32}
V=$1
CC=x86_64-w64-mingw32-gcc
OUT=$R/build/out/gui-$V
mkdir -p $OUT
U=$R/work/pre/utils
if [ $V = pre ]; then G1=$R/work/pre/gui; G5=$R/work/pre/gui; else G1=$R/work/post/gui-gw1; G5=$R/work/post/gui-f5; fi
INC="-I$R/build/shim -I$U/include -I$R/repos/qubes-gui-common/include -I$R/repos/xenbits/xeniface/include"
CF="-O1 -g -D__USE_MINGW_ANSI_STDIO=0 -DUNICODE -D_UNICODE -Wall -Wno-unknown-pragmas -Wno-attributes -municode -mconsole"
# windows-utils.dll (logging) from current main, without vchan-common.c
$CC -O1 -g -D__USE_MINGW_ANSI_STDIO=0 -DUNICODE -D_UNICODE -I$R/build/shim -I$U/include -DWINDOWSUTILS_EXPORTS \
  -Wno-error=incompatible-pointer-types -w -shared \
  -o $OUT/windows-utils.dll $(ls $U/src/*.c | grep -v vchan-common.c) -Wl,--out-implib,$OUT/libwindows-utils.a \
  -lshlwapi -lwtsapi32 -luserenv -lversion -ladvapi32 -lpathcch -lrpcrt4
echo "== [$V] f5-keypress.exe: vchan-handlers.c + xorg-keymap.c from $(git -C $G5 log -1 --format='%h %s')"
python3 $R/build/gui/extract-fn.py $G5/gui-agent/vchan-handlers.c IsKeyDown SynthesizeKeycode HandleKeypress > $OUT/f5-extract.inc
$CC $CF $INC -I$G5/gui-agent -I$G5/include -I$OUT -o $OUT/f5-keypress.exe $R/build/gui/f5-keypress.c $G5/gui-agent/xorg-keymap.c -L$OUT -lwindows-utils
echo "== [$V] gw1-grants.exe: send.c + main.c from $(git -C $G1 log -1 --format='%h %s')"
{ python3 $R/build/gui/extract-fn.py $G1/gui-agent/send.c SendScreenGrants; python3 $R/build/gui/extract-fn.py $G1/gui-agent/main.c StartFrameProcessing; } > $OUT/gw1-extract.inc
$CC $CF $INC -I$G1/gui-agent -I$G1/include -I$OUT -o $OUT/gw1-grants.exe $R/build/gui/gw1-grants.c -L$OUT -lwindows-utils
sha256sum $OUT/*.exe | sed "s|$OUT/||"
