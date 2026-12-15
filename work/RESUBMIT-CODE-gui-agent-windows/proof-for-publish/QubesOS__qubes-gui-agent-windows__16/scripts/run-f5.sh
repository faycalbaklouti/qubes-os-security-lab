#!/bin/bash
# run-f5.sh <arm>: run f5-keypress.exe of that arm under Wine for a valid keycode, the last table index,
# the first index past the tables and a large value. Runs inside the container.
set -uo pipefail
R=/h
A=$1
Xvfb :98 -screen 0 1024x768x24 -nolisten tcp >/dev/null 2>&1 &
XPID=$!
export DISPLAY=:98 WINEPREFIX=/tmp/wineprefix-$A WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
sleep 1
rm -rf "$WINEPREFIX"
wineboot -i >/dev/null 2>&1; wineserver -w
mkdir -p "$WINEPREFIX/drive_c/f5" && cp "$R/out/$A/f5-keypress.exe" "$R/out/$A/windows-utils.dll" "$WINEPREFIX/drive_c/f5/"
echo "### arm $A, gui-agent-windows tree $(cat $R/work/$A/TREE), $(wine --version)"
for k in 0x26 0xff 0x100 0x41414141; do
    echo "--- f5-keypress.exe $k"
    wine 'C:\f5\f5-keypress.exe' "$k" > /tmp/out.$$ 2>&1
    rc=$?
    tr -d '\r' < /tmp/out.$$ | grep -E -v '^\s*$' | sed -n '1,/^Register dump/p' | grep -v '^Register dump' | head -12 | sed 's/^/    /'
    printf '    exit code: %d (0x%x)\n' $rc $rc
    rm -f /tmp/out.$$
    wineserver -w
done
wineserver -k
rm -rf "$WINEPREFIX"
kill $XPID 2>/dev/null
