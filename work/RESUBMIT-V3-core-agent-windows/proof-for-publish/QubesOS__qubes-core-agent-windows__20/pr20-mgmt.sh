#!/bin/bash
# QubesOS/qubes-core-agent-windows#20: raw qubes.OpenURL requests from e2e-l7-mgmt to e2e-l7-win.
# Payloads are printf formats, so a request can end with a NUL byte like any caller can send.
W=e2e-l7-win
call() {
    echo "-- $1"
    echo "   payload (printf format): $(printf '%s' "$2" | head -c 120)"
    printf "$2" | timeout 60 qrexec-client-vm "$W" qubes.OpenURL
    echo "   qrexec-client-vm exit code: $?"
}
call "https URL (normal use)" 'https://www.qubes-os.org/'
call "https URL + newline (normal use)" 'https://www.qubes-os.org/doc/\n'
call "file:// URL of calc.exe" 'file:///C:/Windows/System32/calc.exe'
call "file:// URL of calc.exe + NUL" 'file:///C:/Windows/System32/calc.exe\0'
call "local path of calc.exe + NUL" 'C:\\Windows\\System32\\calc.exe\0'
call "local path of cmd.exe + NUL" 'C:\\Windows\\System32\\cmd.exe\0'
call "https URL + quote + extra argument + NUL" 'https://www.qubes-os.org/" --new-window\0'
long=$(head -c 5000 /dev/zero | tr '\0' a)
call "https URL longer than 4096 bytes" "https://www.qubes-os.org/$long"
