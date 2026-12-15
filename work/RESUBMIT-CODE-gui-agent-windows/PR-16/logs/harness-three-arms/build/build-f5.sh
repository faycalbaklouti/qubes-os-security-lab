#!/bin/bash
# build-f5.sh <arm>: build f5-keypress.exe (the published Trace 49 driver) from work/<arm>/gui, the exact
# gui-agent-windows tree of that arm, with windows-utils.dll from work/utils. Runs inside the container.
set -euo pipefail
R=/h
A=$1
CC=x86_64-w64-mingw32-gcc
OUT=$R/out/$A
G=$R/work/$A/gui
U=$R/work/utils
mkdir -p "$OUT"
INC="-I$R/build/shim -I$U/include -I$R/repos/qubes-gui-common/include -I$R/repos/xenbits/xeniface/include"
CF="-O1 -g -D__USE_MINGW_ANSI_STDIO=0 -DUNICODE -D_UNICODE -Wall -Wno-unknown-pragmas -Wno-attributes -municode -mconsole"
$CC -O1 -g -D__USE_MINGW_ANSI_STDIO=0 -DUNICODE -D_UNICODE -I$R/build/shim -I$U/include -DWINDOWSUTILS_EXPORTS \
  -Wno-error=incompatible-pointer-types -w -shared \
  -o "$OUT/windows-utils.dll" $(ls $U/src/*.c | grep -v vchan-common.c) -Wl,--out-implib,"$OUT/libwindows-utils.a" \
  -lshlwapi -lwtsapi32 -luserenv -lversion -ladvapi32 -lpathcch -lrpcrt4
echo "== [$A] gui-agent-windows tree $(cat $R/work/$A/TREE), vchan-handlers.c sha256 $(sha256sum $G/gui-agent/vchan-handlers.c | cut -c1-16)"
python3 $R/build/gui/extract-fn.py "$G/gui-agent/vchan-handlers.c" IsKeyDown SynthesizeKeycode HandleKeypress > "$OUT/f5-extract.inc"
$CC $CF $INC -I"$G/gui-agent" -I"$G/include" -I"$OUT" -o "$OUT/f5-keypress.exe" $R/build/gui/f5-keypress.c "$G/gui-agent/xorg-keymap.c" -L"$OUT" -lwindows-utils
sha256sum "$OUT/f5-keypress.exe" "$OUT/windows-utils.dll" | sed "s|$OUT/||"
