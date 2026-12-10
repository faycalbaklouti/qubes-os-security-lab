#!/bin/bash
# Runs the Win64 GUI-agent test drivers under wine.  usage: run-gui.sh <pre|post>
set -uo pipefail
R=${QWT_RUN_DIR:-/tmp/qwt-win32}
V=$1
Xvfb :98 -screen 0 1024x768x24 -nolisten tcp >/dev/null 2>&1 &
XPID=$!
export DISPLAY=:98 WINEPREFIX=/tmp/wineprefix-gui-$V WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
sleep 1
rm -rf $WINEPREFIX
wineboot -i >/dev/null 2>&1; wineserver -w
mkdir -p $WINEPREFIX/drive_c/qwt-gui && cp $R/build/out/gui-$V/*.exe $R/build/out/gui-$V/*.dll $WINEPREFIX/drive_c/qwt-gui/
echo "### gui agent ($V), $(wine --version), binaries from build/out/gui-$V"
run() {
    echo "--- $*"
    wine "C:\\qwt-gui\\$1" "${@:2}" > /tmp/gui-out.$$ 2>&1
    rc=$?
    tr -d '\r' < /tmp/gui-out.$$ | grep -E -v '^\s*$' | sed -n '1,/^Register dump/p' | grep -v '^Register dump' | head -20 | sed 's/^/    /'
    rm -f /tmp/gui-out.$$
    printf '    exit code: %d (0x%x)\n' $rc $rc
    wineserver -w
}
run f5-keypress.exe 0x26
run f5-keypress.exe 0x41414141
run gw1-grants.exe 1920 1080 800 600
run gw1-grants.exe 1024 768 2560 1440
wineserver -k
rm -rf $WINEPREFIX
kill $XPID 2>/dev/null
