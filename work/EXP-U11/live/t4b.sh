#!/bin/bash
# EXP-U11 T4: does file-sender.exe (qvm-copy from Windows) follow directory symlinks it received earlier?
cd /root/e2e/EXP-U11; . ./lib.sh
exec > t4b-filesender.log 2>&1
echo "=== T4b $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-windows-tools)"
INC='%USERPROFILE%\Documents\QubesIncoming\e2e-u11-snd'
$Q qvm-run --pass-io $W "rmdir /s /q $INC" >/dev/null 2>&1
snd 'rm -rf ~/QubesIncoming/e2e-u11-win'
echo "--- step 1: e2e-u11-snd sends a folder with a directory symlink, and one unrelated file"
snd "timeout 60 qrexec-client-vm $W qubes.Filecopy /usr/bin/python3 pack.py 'd:other' 'f:other/not-selected.txt:from-another-transfer' 'd:fwd' 'f:fwd/photo.txt:holiday' 'l:fwd/more:../other' 2>&1; echo exit=\$?"
printf '%s\n' 'cmd /c "dir /s /a %USERPROFILE%\Documents\QubesIncoming\e2e-u11-snd" | Select-String "SYMLINK|Directory of|txt"' '"file-sender.exe sha256 " + (Get-FileHash "C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe").Hash.ToLower()' | wps
echo "--- step 2: in e2e-u11-win, copy only the folder 'fwd' back to e2e-u11-snd (what Send To > Copy to other qube runs)"
$Q qvm-run --pass-io $W "\"C:\\Program Files\\Qubes Tools\\bin\\qrexec-client-vm.exe\" e2e-u11-snd^|qubes.Filecopy^|user^|\"C:\\Program Files\\Qubes Tools\\qubes-rpc-services\\file-sender.exe\" $INC\\fwd" 2>&1 | sed "1,4d"
sleep 20
echo "--- step 3: what e2e-u11-snd received (find, first 40 entries; depth of the deepest path)"
snd 'cd ~/QubesIncoming/e2e-u11-win 2>/dev/null && { find . | sort | head -40; echo "entries: $(find . | wc -l)"; echo "deepest path components: $(find . | awk -F/ "{ if (NF > m) m = NF } END { print m - 1 }")"; echo "content of files: $(grep -r . . | tr '\n' ' ')"; } || echo "nothing received"'
echo "--- step 4: file-sender state in the Windows qube"
printf '%s\n' 'Get-Process file-sender -ErrorAction SilentlyContinue | ForEach-Object { "file-sender pid={0} still running, window title: {1}" -f $_.Id, $_.MainWindowTitle }' 'Get-Process file-sender -ErrorAction SilentlyContinue | Stop-Process -Force' '"done"' | wps
