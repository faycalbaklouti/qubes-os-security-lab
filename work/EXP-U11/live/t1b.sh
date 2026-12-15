#!/bin/bash
# EXP-U11 T1b: follow-up on symlink targets and colon handling
cd /root/e2e/EXP-U11; . ./lib.sh
exec > t1b-filecopy.log 2>&1
echo "=== T1b $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
run() { local label=$1; shift; echo "--- $label: $*"; local args=""; for a in "$@"; do args="$args '$a'"; done
  snd "timeout 60 qrexec-client-vm $W qubes.Filecopy /usr/bin/python3 pack.py $args 2>&1; echo exit=\$?"; }
run drive-colon      'f:C\x3a/Users/Public/u11-esc7.txt:x'
run ads-colon        'f:u11-ads.txt\x3astream:x'
run link-dotspace2   'd:u11m' 'l:u11m/ds2:.. /.. /.. /.. /.. /.. /Windows/win.ini'
run link-dots3       'l:u11m/ds3:.../.../.../.../Windows/win.ini'
run link-trailsp     'l:u11m/ds4:..  /..  /x'
run write-dotspace   'd:u11m/.. ' 'f:u11m/.. /u11-esc12.txt:x'
run link-to-link     'l:u11m/a:b' 'l:u11m/b:../../u11-esc13'
echo "--- receiver state"
cat > t1b.ps1 <<'P'
$b = "$env:USERPROFILE\Documents\QubesIncoming"
cmd /c "dir /s /a `"$b\e2e-u11-snd\u11m`" `"$b\e2e-u11-snd\u11l`"" | Select-String "SYMLINK|Directory of|esc|<DIR>"
foreach ($l in "u11l\ds","u11m\ds2","u11m\ds3","u11m\ds4") {
  $p = "$b\e2e-u11-snd\$l"
  if (Test-Path -LiteralPath $p) { try { "read through $l -> " + ((Get-Content -LiteralPath $p -TotalCount 1 -ErrorAction Stop)) } catch { "read through $l failed: " + $_.Exception.Message } } else { "$l not present / dangling" }
}
"--- escapes (expect none):"
Get-ChildItem -Force -Recurse -ErrorAction SilentlyContinue -Filter "u11-esc*" C:\Users | ForEach-Object { "FOUND: " + $_.FullName }
"--- end"
P
wps < t1b.ps1
