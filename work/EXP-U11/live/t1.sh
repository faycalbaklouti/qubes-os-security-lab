#!/bin/bash
# EXP-U11 T1: qubes.Filecopy path handling in file-receiver.exe, live (sender = e2e-u11-snd, receiver = e2e-u11-win)
cd /root/e2e/EXP-U11; . ./lib.sh
exec > t1-filecopy.log 2>&1
echo "=== T1 $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-windows-tools)"
snd_put pack.py pack.py
printf '%s\n' '"file-receiver.exe sha256 " + (Get-FileHash "C:\Program Files\Qubes Tools\qubes-rpc-services\file-receiver.exe").Hash.ToLower()' '(Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").DisplayVersion' 'whoami' 'whoami /priv | Select-String SymbolicLink' | wps
run() { # run <label> <spec...>
  local label=$1; shift
  echo "--- $label: $*"
  local args=""; for a in "$@"; do args="$args '$a'"; done
  snd "timeout 60 qrexec-client-vm $W qubes.Filecopy /usr/bin/python3 pack.py $args 2>&1; echo exit=\$?"
}
run plain            'f:u11-plain.txt:hello'
run dotdot-slash     'f:../u11-esc1.txt:x'
run dotdot-bslash    'f:..\\..\\u11-esc2.txt:x'
run dotdot-space     'd:u11d' 'f:u11d/.. /.. /u11-esc3.txt:x'
run dotdot-dot       'f:u11d/.../u11-esc4.txt:x'
run abs-root         'f:/Users/Public/u11-esc5.txt:x'
run abs-bslash       'f:\\Users\\Public\\u11-esc6.txt:x'
run drive            'f:C:/Users/Public/u11-esc7.txt:x'
run unc-local        'f://127.0.0.1/c$/Users/Public/u11-esc8.txt:x'
run unc-qmark        'f://?/GLOBALROOT/Device/HarddiskVolume3/Users/Public/u11-esc9.txt:x'
run unc-dot          'f://./NUL:x'
run ads              'f:u11-plain.txt:stream:x'
run dev-NUL          'f:NUL:x'
run dev-CON          'f:CON:x'
run dev-COM1         'f:COM1:x'
run dev-AUXtxt       'f:aux.txt:x'
run dev-CONOUT       'f:CONOUT$:x'
run trail-dot        'f:u11-trail.txt.:x'
run trail-space      'f:u11-trail2.txt :x'
run link-inside      'd:u11l' 'l:u11l/in:../u11-plain.txt'
run link-up          'l:u11l/up:../..'
run link-up3         'l:u11l/up3:../../../..'
run link-abs         'l:u11l/abs:/Windows/win.ini'
run link-unc         'l:u11l/unc://127.0.0.1/c$/Windows/win.ini'
run link-then-write  'l:u11l/self:..' 'f:u11l/self/u11l/self/u11-via-link.txt:x'
run link-dotspace    'l:u11l/ds:.. /.. /.. /win.ini'
run overlong-slash   'f:u11d\xc0\xaf..\xc0\xaf..\xc0\xafu11-esc10.txt:x'
run fullwidth        'f:u11d\xef\xbc\x8f..\xef\xbc\x8fu11-esc11.txt:x'
run long300          "f:$(printf 'a%.0s' $(seq 1 200))/x.txt:x"
echo "--- receiver state"
printf '%s\n' '$b = "$env:USERPROFILE\Documents\QubesIncoming"' 'Get-ChildItem -Force -Recurse $b\e2e-u11-snd | ForEach-Object { "{0} {1} {2} {3}" -f $_.Mode, $_.Length, $_.FullName.Substring($b.Length), $_.Target }' '"--- escapes (expect none):"' 'Get-ChildItem -Force -Recurse -ErrorAction SilentlyContinue -Filter "u11-esc*" C:\Users | ForEach-Object { "ESCAPED: " + $_.FullName }' 'Get-ChildItem -Force -ErrorAction SilentlyContinue -Filter "u11-*" $b, "$env:USERPROFILE\Documents" | ForEach-Object { "OUTSIDE: " + $_.FullName }' '"--- end"' | wps
