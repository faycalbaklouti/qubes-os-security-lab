#!/bin/bash
# Runs the real Win64 open-url.exe, vm-file-editor.exe and the qrexec_trigger
# test under wine in a fresh, throwaway prefix.  usage: run-tests.sh <pre|post>
set -uo pipefail
R=${QWT_RUN_DIR:-/tmp/qwt-win32}
V=$1
B=$R/build/out/$V
Xvfb :99 -screen 0 1024x768x24 -nolisten tcp >/dev/null 2>&1 &
XPID=$!
export DISPLAY=:99
sleep 1
export WINEPREFIX=/tmp/wineprefix-$V WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
rm -rf $WINEPREFIX
echo "### $V: $(wine --version), fresh prefix, binaries from build/out/$V"
wineboot -i >/dev/null 2>&1; wineserver -w
C=$WINEPREFIX/drive_c
T=$C/qwt-test
mkdir -p $T
cp $B/*.exe $B/*.dll $T/
x86_64-w64-mingw32-gcc -D__USE_MINGW_ANSI_STDIO=0 -municode -mconsole -O1 -o $T/marker.exe $R/build/wine/marker.c
# "calc.exe" in this throwaway prefix is the marker, so a launch is recorded
cp $T/marker.exe $C/windows/system32/calc.exe
cp $T/marker.exe $T/browser.exe
cp $T/marker.exe $T/editor.exe
# a web browser and a text editor (both the marker) for http(s) and .txt
cat > $T/assoc.reg <<'REG'
Windows Registry Editor Version 5.00

[HKEY_CLASSES_ROOT\http\shell\open\command]
@="\"C:\\qwt-test\\browser.exe\" \"%1\""

[HKEY_CLASSES_ROOT\https\shell\open\command]
@="\"C:\\qwt-test\\browser.exe\" \"%1\""

[HKEY_CLASSES_ROOT\.txt]
@="txtfile"

[HKEY_CLASSES_ROOT\txtfile\shell\open\command]
@="\"C:\\qwt-test\\editor.exe\" \"%1\""
REG
wine regedit /S 'C:\qwt-test\assoc.reg' >/dev/null 2>&1; wineserver -w
echo "marker program installed as C:\\windows\\system32\\calc.exe, the http/https handler (browser.exe) and the .txt handler (editor.exe)"
LOG=$T/marker-log.txt

show_marker() {
    if [ -s $LOG ]; then sed 's/^\xEF\xBB\xBF//; s/^/    marker: /' $LOG; else echo "    marker: (nothing ran)"; fi
    rm -f $LOG
}

echo
echo "===== qubes.OpenURL -> open-url.exe ($V) ====="
echo "(benign: what a Linux qube sends, url + newline; attack: bytes a compromised calling qube can send)"
openurl() { # label file-with-request
    echo "--- $1 request bytes: $(od -An -c "$2" | tr -s ' ' | tr -d '\n')"
    wine 'C:\qwt-test\open-url.exe' < "$2" 2>&1 | tr -d '\r' | sed 's/^/    stderr: /'
    echo "    open-url.exe exit code: ${PIPESTATUS[0]}"
    wineserver -w
    show_marker
}
Q=/tmp/req.$$
printf 'https://www.qubes-os.org/\n' > $Q; openurl benign $Q
printf 'file:///C:/Windows/System32/calc.exe\0' > $Q; openurl attack $Q
printf '%s\0' 'C:\Windows\System32\calc.exe' > $Q; openurl attack $Q
printf '%s\0' 'https://www.qubes-os.org/" C:\Windows\System32\calc.exe' > $Q; openurl attack $Q
rm -f $Q

send_file() { # name content_file
    python3 - "$1" "$2" 2>/dev/null <<'PY'
import sys
name = sys.argv[1].encode()
sys.stdout.buffer.write(name + b"\0" * (256 - len(name)) + open(sys.argv[2], "rb").read())
PY
}
echo
echo "===== qubes.OpenInVM -> vm-file-editor.exe ($V) ====="
printf '@echo off\r\necho BAT RAN> C:\\qwt-test\\bat-ran.txt\r\n' > $T/payload.bat.src
printf 'just some notes\n' > $T/notes.src
for spec in "payload.exe:$T/marker.exe" "PAYLOAD.EXE:$T/marker.exe" "payload.exe.:$T/marker.exe" "payload.bat:$T/payload.bat.src" "notes.txt:$T/notes.src" "README:$T/notes.src"; do
    name=${spec%%:*}; src=${spec#*:}
    echo "--- file name sent by the calling qube: '$name' ($(stat -c %s $src) bytes; $(file -b $src | cut -c1-40))"
    if [ "$name" = README ]; then
        export WINEDEBUG=trace+exec
        send_file "$name" "$src" | wine 'C:\qwt-test\vm-file-editor.exe' > /tmp/vmfe-out.$$ 2> /tmp/vmfe-err.$$ &
        VPID=$!
        sleep 15
        for p in /proc/[0-9]*; do c=$(tr '\0' ' ' < $p/cmdline 2>/dev/null); case "$c" in *[Ee][Xx][Ee]*) case "$c" in *svchost*|*winedevice*|*rpcss*|*services.exe*|*plugplay*|*explorer.exe\ /desktop*|*wineserver*) ;; *) echo "    still running after 15 s: $c";; esac;; esac; done
        wineserver -k; wait $VPID; rc="(stopped by the test after 15 s)"
        export WINEDEBUG=-all
    else
        send_file "$name" "$src" | wine 'C:\qwt-test\vm-file-editor.exe' > /tmp/vmfe-out.$$ 2> /tmp/vmfe-err.$$
        rc=$?
    fi
    wineserver -w
    tr -d '\r' < /tmp/vmfe-err.$$ | grep -v ':trace:' | grep -E -v '^\s*$' | sed 's/^/    stderr: /' | head -8
    tr -d '\r' < /tmp/vmfe-err.$$ | grep -E 'trace:exec:ShellExecuteExW|trace:exec:SHELL_execute ' | head -2 | cut -c1-220 | sed 's/^/    wine trace: /'
    echo "    vm-file-editor.exe exit code: $rc"
    rm -f /tmp/vmfe-out.$$ /tmp/vmfe-err.$$
    show_marker
    if [ -f $T/bat-ran.txt ]; then echo "    payload.bat ran, it wrote: $(tr -d '\r' < $T/bat-ran.txt)"; rm -f $T/bat-ran.txt; fi
done

echo
echo "===== qrexec_trigger pipe -> qrexec-agent pipe client code ($V) ====="
for user in '(null)' 'Administrator' "$(whoami)"; do
    echo "--- local client asks for handler user '$user'"
    wine 'C:\qwt-test\f1-trigger-server.exe' 'C:\qwt-test\qrexec-client-vm.exe' "dom0|qubes.NotifyTools|$user|C:\\Windows\\System32\\cmd.exe /c whoami" 2>&1 | tr -d '\r' | sed 's/^/    /'
    wineserver -w
done
wineserver -k
rm -rf $WINEPREFIX
kill $XPID 2>/dev/null
