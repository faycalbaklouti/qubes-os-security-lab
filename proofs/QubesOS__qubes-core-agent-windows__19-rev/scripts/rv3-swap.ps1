# Runs as SYSTEM from a scheduled task: installs qrexec-agent.exe and windows-utils.dll of a variant
# (C:\rv3w\build\<variant>\, or C:\rv3w\stock\ for "stock"). A file in use is renamed first. dom0 restarts the qube afterwards.
param([string]$v = "stock")
$log = "C:\rv3w\swap.log"
$dest = @{ "windows-utils.dll" = "C:\Windows\System32"; "qrexec-agent.exe" = "C:\Program Files\Qubes Tools\bin" }
$srcDir = if ($v -eq "stock") { "C:\rv3w\stock" } else { "C:\rv3w\build\$v" }
Start-Sleep 5
"=== swap to '$v' at $(Get-Date -Format o)" | Add-Content $log
Stop-Service QubesGuiWatchdog -Force -ErrorAction SilentlyContinue
Get-Process gui-agent -ErrorAction SilentlyContinue | Stop-Process -Force
Stop-Service QrexecAgent -Force -ErrorAction SilentlyContinue
Start-Sleep 3
foreach ($f in $dest.Keys) {
    $src = Join-Path $srcDir $f
    $d = Join-Path $dest[$f] $f
    Get-ChildItem "$d.rv3old-*" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
    $want = (Get-FileHash $src).Hash
    if ((Get-FileHash $d).Hash -eq $want) { "$f already matches $v" | Add-Content $log; continue }
    try { Copy-Item $src $d -Force -ErrorAction Stop }
    catch {
        "$f in use, renaming: $($_.Exception.Message)" | Add-Content $log
        Move-Item $d "$d.rv3old-$((Get-Date).Ticks)" -Force
        Copy-Item $src $d -Force
    }
    if ((Get-FileHash $d).Hash -ne $want) { "ERROR $f does not match $src" | Add-Content $log }
}
foreach ($f in $dest.Keys) { "{0,-20} {1}" -f $f, (Get-FileHash (Join-Path $dest[$f] $f)).Hash.ToLower() | Add-Content $log }
Start-Service QrexecAgent
Start-Service QubesGuiWatchdog -ErrorAction SilentlyContinue
"SWAP_DONE $v" | Add-Content $log
