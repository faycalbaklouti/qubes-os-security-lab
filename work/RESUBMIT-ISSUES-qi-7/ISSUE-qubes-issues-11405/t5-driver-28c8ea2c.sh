# Read 2026-12-15 from tracker commit 28c8ea2c, work/EXP-U11/finding-02/poc/t5.sh: the driver of the 12 Dec run in the issue.
#!/bin/bash
# EXP-U11 T5 (finding-02 before/after): file-sender.exe and directory symlinks inside a copied folder.
# Sender builds: "installed" = QWT 4.3.0-1 as shipped; "stock" / "patched" = mingw-w64 test builds of
# qubes-core-agent-windows main (02d51a1) without / with the patch, run from C:\Users\Public\u11.
cd /root/e2e/EXP-U11; . ./lib.sh
exec > t5-filesender-before-after.log 2>&1
echo "=== T5 $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-windows-tools); KSM in dom0: $(cat /sys/kernel/mm/ksm/run)"
INC='%USERPROFILE%\Documents\QubesIncoming\e2e-u11-snd'
snd 'mkdir -p x' ; snd_put file-sender-stock.exe x/file-sender-stock.exe; snd_put file-sender-patched.exe x/file-sender-patched.exe
snd "qvm-copy-to-vm $W x/file-sender-stock.exe x/file-sender-patched.exe >/dev/null 2>&1; sha256sum x/*.exe"
printf '%s\n' 'New-Item -ItemType Directory -Force C:\Users\Public\u11 | Out-Null' 'Move-Item -Force "$env:USERPROFILE\Documents\QubesIncoming\e2e-u11-snd\file-sender-*.exe" C:\Users\Public\u11\' 'Get-ChildItem C:\Users\Public\u11\*.exe, "C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" | ForEach-Object { "{0}  {1}" -f (Get-FileHash $_.FullName).Hash.ToLower(), $_.FullName }' | wps
scenario() { # scenario <name> <what to copy> <pack specs...>
  local name=$1 what=$2; shift 2
  local args=""; for a in "$@"; do args="$args '$a'"; done
  for build in installed stock patched; do
    case $build in
      installed) exe='C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe';;
      *) exe="C:\\Users\\Public\\u11\\file-sender-$build.exe";;
    esac
    $Q qvm-run --pass-io $W "rmdir /s /q $INC" >/dev/null 2>&1
    snd 'rm -rf ~/QubesIncoming/e2e-u11-win'
    snd "timeout 60 qrexec-client-vm $W qubes.Filecopy /usr/bin/python3 pack.py $args >/dev/null 2>&1"
    echo "--- scenario $name, sender build: $build"
    echo "    e2e-u11-snd first sent: $*"
    echo "    e2e-u11-win then copies only '$what' to e2e-u11-snd; e2e-u11-snd received:"
    $Q qvm-run --pass-io $W "\"C:\\Program Files\\Qubes Tools\\bin\\qrexec-client-vm.exe\" e2e-u11-snd^|qubes.Filecopy^|user^|\"$exe\" $INC\\$what" >/dev/null 2>&1
    sleep 15
    snd 'cd ~/QubesIncoming/e2e-u11-win 2>/dev/null && find . -mindepth 1 | sort | sed "s/^/      /" || echo "      (nothing)"'
    printf '%s\n' '$p = Get-Process file-sender* -ErrorAction SilentlyContinue' 'if ($p) { $p | ForEach-Object { "    sender still running after 15 s (pid {0}); stopped by the test" -f $_.Id }; $p | Stop-Process -Force } else { "    sender has exited" }' | wps
  done
}
scenario link-to-sibling fwd 'd:other' 'f:other/not-selected.txt:x' 'd:fwd' 'f:fwd/photo.txt:holiday' 'l:fwd/more:../other'
scenario link-to-parent  fwd 'd:fwd' 'f:fwd/photo.txt:holiday' 'l:fwd/up:..'
scenario no-links-regression fwd 'd:fwd' 'f:fwd/photo.txt:holiday' 'd:fwd/sub' 'f:fwd/sub/notes.txt:n' 'd:fwd/sub/empty'
echo "=== end $(date -u +%FT%TZ)"
